import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../friends/api.dart' show ApiException, maxJsonResponseBytes, normaliseServerUrl, sendBoundedRequest, validateServerUri;
import 'day_file.dart' show sha256Hex;
import 'models.dart';

export '../friends/api.dart' show ApiException;

/// Hard byte cap for a downloaded gzipped day file.
const int maxDayResponseBytes = 25 * 1024 * 1024;

/// What the app asks of the server about an account: signing in, and the
/// backed-up days. The same server the friends feature talks to, and the same
/// [ApiException] when it goes wrong. Abstract so the sync engine and the
/// screens can be tested without a network.
abstract class AccountApi {
  /// Whether [serverUrl] has accounts at all: null when it does not (an older
  /// server, or one set up without them).
  Future<AccountConfig?> config(String serverUrl);

  /// Have a sign-in code emailed to [email].
  Future<void> requestCode({required String serverUrl, required String email});

  /// Swap the emailed [code] for a session. [device] names this phone in the
  /// account's list of sessions.
  Future<AccountCredentials> signIn({required String serverUrl, required String email, required String code, String? device});

  Future<AccountSnapshot> account(AccountCredentials c);

  /// End this phone's session. The account and its days stay.
  Future<void> signOut(AccountCredentials c);

  /// Delete the account and everything the server stores for it.
  Future<void> deleteAccount(AccountCredentials c);

  /// Store [gzip] (a gzipped GPX file) as [day], replacing what was there.
  Future<RemoteDay> putDay(AccountCredentials c, int day, List<int> gzip);

  /// The file stored as [day], as it was uploaded.
  Future<Uint8List> getDay(AccountCredentials c, int day);

  Future<void> deleteDay(AccountCredentials c, int day);
}

/// Answers of the account calls that the app acts on.
extension AccountApiErrors on ApiException {
  /// The session is gone: signed out elsewhere, or the account was deleted.
  bool get isSignedOut => status == 401;

  /// Worth another try later, for the calls of [AccountApi]: no connection,
  /// server trouble or rate limiting.
  bool get isAccountTransient => status == null || status! >= 500 || status == 429 || status == 408;
}

class HttpAccountApi implements AccountApi {
  final http.Client _client;
  final Duration timeout;

  /// For a day file on its way up or down: megabytes over a mountain's signal.
  final Duration transferTimeout;
  final String userAgent;

  HttpAccountApi({
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
    this.transferTimeout = const Duration(minutes: 2),
    this.userAgent = 'SkiTracker/1.0',
  }) : _client = client ?? http.Client();

  Future<http.Response> _raw(
    String method,
    String url, {
    Map<String, dynamic>? body,
    List<int>? gzip,
    String? token,
    String accept = 'application/json',
    Duration? within,
    int maxBytes = maxJsonResponseBytes,
  }) async {
    final Uri uri;
    try {
      uri = validateServerUri(url, allowQuery: false);
    } on FormatException {
      throw const ApiException(400, 'bad_url', 'The server address is not a valid URL');
    }
    final req = http.Request(method, uri);
    req.headers['User-Agent'] = userAgent;
    req.headers['Accept'] = accept;
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    } else if (gzip != null) {
      req.headers['Content-Type'] = 'application/gzip';
      req.bodyBytes = gzip;
    }
    return sendBoundedRequest(_client, req, limit: within ?? timeout, maxBytes: maxBytes);
  }

  static Map<String, dynamic>? _json(http.Response res) {
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static ApiException _failure(http.Response res) {
    final json = _json(res);
    final err = json?['error'];
    final msg = json?['message'];
    return ApiException(
      res.statusCode,
      err is String ? err : 'http_${res.statusCode}',
      msg is String ? msg : 'Unexpected answer from the server',
    );
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String url, {
    Map<String, dynamic>? body,
    List<int>? gzip,
    String? token,
    Duration? within,
  }) async {
    final res = await _raw(method, url, body: body, gzip: gzip, token: token, within: within);
    final json = _json(res);
    if (res.statusCode >= 200 && res.statusCode < 300 && json != null) return json;
    throw _failure(res);
  }

  Future<void> _sendVoid(
    String method,
    String url, {
    Map<String, dynamic>? body,
    String? token,
    Duration? within,
  }) async {
    final res = await _raw(method, url, body: body, token: token, within: within);
    if (res.statusCode == 204 || (res.statusCode >= 200 && res.statusCode < 300)) return;
    throw _failure(res);
  }

  String _dayUrl(AccountCredentials c, int day) => '${c.serverUrl}/api/account/days/$day';

  @override
  Future<AccountConfig?> config(String serverUrl) async {
    final res = await _raw('GET', '${normaliseServerUrl(serverUrl)}/api/account/config');
    // No such route: a server without accounts.
    if (res.statusCode == 404) return null;
    final json = _json(res);
    if (res.statusCode != 200 || json == null) throw _failure(res);
    return AccountConfig.fromJson(json);
  }

  @override
  Future<void> requestCode({required String serverUrl, required String email}) async {
    await _send('POST', '${normaliseServerUrl(serverUrl)}/api/account/code', body: {'email': email});
  }

  @override
  Future<AccountCredentials> signIn({required String serverUrl, required String email, required String code, String? device}) async {
    final base = normaliseServerUrl(serverUrl);
    final j = await _send('POST', '$base/api/account/session', body: {
      'email': email,
      'code': code,
      if (device != null && device.isNotEmpty) 'device': device,
    });
    final jEmail = j['email'];
    final resolvedEmail = jEmail is String && jEmail.isNotEmpty ? jEmail : email;
    final c = AccountCredentials.fromJson({...j, 'email': resolvedEmail, 'serverUrl': base});
    if (c == null) throw const ApiException(502, 'bad_response', 'The server sent an incomplete answer');
    return c;
  }

  @override
  Future<AccountSnapshot> account(AccountCredentials c) async =>
      AccountSnapshot.fromJson(await _send('GET', '${c.serverUrl}/api/account', token: c.token));

  @override
  Future<void> signOut(AccountCredentials c) async {
    await _sendVoid('DELETE', '${c.serverUrl}/api/account/session', token: c.token);
  }

  @override
  Future<void> deleteAccount(AccountCredentials c) async {
    await _sendVoid('DELETE', '${c.serverUrl}/api/account', token: c.token);
  }

  @override
  Future<RemoteDay> putDay(AccountCredentials c, int day, List<int> gzip) async {
    final j = await _send('PUT', _dayUrl(c, day), gzip: gzip, token: c.token, within: transferTimeout);
    return RemoteDay.fromJson({'day': day, ...j}) ?? RemoteDay(day: day, size: gzip.length);
  }

  @override
  Future<Uint8List> getDay(AccountCredentials c, int day) async {
    final res = await _raw(
      'GET',
      _dayUrl(c, day),
      token: c.token,
      accept: 'application/gzip',
      within: transferTimeout,
      maxBytes: maxDayResponseBytes,
    );
    if (res.statusCode != 200) throw _failure(res);
    final contentType = res.headers['content-type']?.toLowerCase() ?? '';
    if (contentType.contains('text/html')) {
      throw const ApiException(502, 'bad_response', 'Unexpected answer from the server');
    }
    final expectedHash = res.headers['x-content-sha256']?.trim().toLowerCase();
    if (expectedHash != null && expectedHash.isNotEmpty) {
      if (sha256Hex(res.bodyBytes) != expectedHash) {
        throw const ApiException(502, 'checksum_mismatch', 'Downloaded day file failed verification');
      }
    }
    return res.bodyBytes;
  }

  @override
  Future<void> deleteDay(AccountCredentials c, int day) async {
    await _sendVoid('DELETE', _dayUrl(c, day), token: c.token);
  }

  void close() => _client.close();
}
