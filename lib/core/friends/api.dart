import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Failure talking to the friend server.
class ApiException implements Exception {
  /// HTTP status, or null when the request never got an answer (offline, DNS,
  /// timeout, TLS...).
  final int? status;
  final String code;
  final String message;
  const ApiException(this.status, this.code, this.message);

  /// Worth retrying later: no connectivity, server trouble or rate limiting.
  bool get isTransient =>
      code != 'unsupported' && code != 'no_group' && (status == null || status! >= 500 || status == 429 || status == 408);

  /// The server no longer knows this member (purged after 3 idle days, or left).
  bool get isMemberGone => status == 403 && code == 'member_gone';

  /// The server has no such route: it is older than this app. Only meaningful
  /// for the calls of [FriendsApiV2]; it is a permanent answer, not worth a retry.
  bool get isUnsupported =>
      code == 'unsupported' ||
      (status == 404 && (code == 'not_found' || code == 'http_404')) ||
      (status == 405 && (code == 'method_not_allowed' || code == 'http_405')) ||
      status == 501;

  @override
  String toString() => status == null ? message : '$message (HTTP $status)';
}

/// The server operations the app needs. Abstract so the sync engine can be
/// tested without a network.
abstract class FriendsApi {
  Future<GroupCredentials> createGroup({required String serverUrl, required String name, String? groupName});
  Future<GroupCredentials> joinGroup({required String serverUrl, required String code, required String name});
  Future<MembersSnapshot> postPositions(GroupCredentials c, List<SharedPosition> positions);
  Future<MembersSnapshot> getMembers(GroupCredentials c);
  Future<void> rename(GroupCredentials c, String name);
  Future<void> leave(GroupCredentials c);
}

/// What the server learned after the first release: trails, day stats, the
/// meet-up point, quick statuses and renaming the group.
///
/// It is a separate interface so that [FriendsApi] (and every test double
/// written against it) stays as it was. The sync engine uses these calls when
/// its api implements this, and quietly does without when it does not.
///
/// Against an older server the first two behave exactly like their [FriendsApi]
/// versions (the extra arguments are ignored there); the others throw an
/// [ApiException] with [ApiException.isUnsupported] set.
abstract class FriendsApiV2 implements FriendsApi {
  /// [stats]: our day so far, stored by the server for the group leaderboard.
  @override
  Future<MembersSnapshot> postPositions(GroupCredentials c, List<SharedPosition> positions, {SharedDayStats? stats});

  /// With [trail] every member carries its recent track. [trailSince] (the
  /// [MembersSnapshot.serverTime] of the previous answer that had trails)
  /// limits that to the points the server received since.
  @override
  Future<MembersSnapshot> getMembers(GroupCredentials c, {bool trail = false, int? trailSince});

  /// Set the group's meeting point (replacing any other). [time]: epoch ms.
  Future<MembersSnapshot> setMeetup(
    GroupCredentials c, {
    required double lat,
    required double lon,
    String? label,
    int? time,
  });

  Future<MembersSnapshot> clearMeetup(GroupCredentials c);

  /// Put up a short status for the group. The server drops it after
  /// [ttlMinutes] (default 30, at most 240).
  Future<MembersSnapshot> setStatus(GroupCredentials c, String text, {int? ttlMinutes});

  Future<MembersSnapshot> clearStatus(GroupCredentials c);

  /// Rename the group (any member may). Everyone sees it on their next sync.
  Future<MembersSnapshot> renameGroup(GroupCredentials c, String name);

  /// Our day's numbers on their own, without a position (not recording).
  Future<MembersSnapshot> putStats(GroupCredentials c, SharedDayStats stats);
}

/// Lift speeds learned from recorded rides, kept by the server per lift.
abstract class LiftSpeedApi {
  /// Send rides: each the lift's way id and metres per second along it.
  Future<void> postLiftSpeeds(GroupCredentials c, List<({int wayId, double speed})> rides);

  /// By way id the speed over everyone's rides and their number; only the
  /// lifts changed since [since] (the server's clock of an earlier answer).
  Future<({int serverTime, Map<int, ({double v, int n})> lifts})> getLiftSpeeds(GroupCredentials c, {int since = 0});
}

final _hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*://');
const _loopbackHosts = {'127.0.0.1', '::1', 'localhost'};

/// Default byte cap for JSON API responses.
const int maxJsonResponseBytes = 2 * 1024 * 1024;

String normaliseServerUrl(String url) {
  var u = url.trim();
  if (u.isEmpty) return u;
  if (!_hasScheme.hasMatch(u)) u = 'https://$u';
  while (u.endsWith('/')) {
    u = u.substring(0, u.length - 1);
  }
  return u;
}

/// Validates a server URL or request URI: requires `https` (allowing `http`
/// only for loopback hosts for local tests), a non-empty host, no userinfo,
/// no fragment, and optionally no query string. Throws [FormatException].
Uri validateServerUri(String url, {bool allowQuery = true}) {
  final uri = Uri.parse(url);
  final scheme = uri.scheme.toLowerCase();
  final host = uri.host.toLowerCase().replaceAll('[', '').replaceAll(']', '');
  if (host.isEmpty) throw const FormatException('no host');
  if (scheme != 'https' && !(scheme == 'http' && _loopbackHosts.contains(host))) {
    throw const FormatException('https required');
  }
  if (uri.userInfo.isNotEmpty) throw const FormatException('userinfo not allowed');
  if (uri.hasFragment) throw const FormatException('fragment not allowed');
  if (!allowQuery && uri.hasQuery) throw const FormatException('query not allowed');
  return uri;
}

/// Whether [url] is an acceptable base server address (HTTPS or loopback HTTP,
/// no userinfo, query, or fragment).
bool isValidServerUrl(String url) {
  try {
    validateServerUri(url, allowQuery: false);
    return true;
  } on FormatException {
    return false;
  }
}

final class _ResponseOverflow implements Exception {
  const _ResponseOverflow();
}

/// Sends [req] via [client] with a single shared timeout budget [limit] and a
/// strict response body byte cap [maxBytes].
Future<http.Response> sendBoundedRequest(
  http.Client client,
  http.Request req, {
  required Duration limit,
  required int maxBytes,
}) async {
  req.followRedirects = false;
  final sw = Stopwatch()..start();
  Duration remaining() {
    final left = limit - sw.elapsed;
    if (left <= Duration.zero) throw TimeoutException('request timed out');
    return left;
  }

  try {
    final streamed = await client.send(req).timeout(remaining());
    final declared = streamed.contentLength;
    if (declared != null && declared > maxBytes) {
      await streamed.stream.listen(null).cancel();
      throw const ApiException(502, 'response_too_large', 'The server sent an answer that is too large');
    }
    final builder = BytesBuilder(copy: false);
    var total = 0;
    final sub = streamed.stream;
    final completer = Completer<Uint8List>();
    late final StreamSubscription<List<int>> subscription;
    subscription = sub.listen(
      (chunk) {
        total += chunk.length;
        if (total > maxBytes) {
          subscription.cancel();
          if (!completer.isCompleted) completer.completeError(const _ResponseOverflow());
          return;
        }
        builder.add(chunk);
      },
      onError: (Object e, StackTrace st) {
        if (!completer.isCompleted) completer.completeError(e, st);
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete(builder.takeBytes());
      },
      cancelOnError: true,
    );
    final Uint8List bytes;
    try {
      bytes = await completer.future.timeout(remaining());
    } on TimeoutException {
      await subscription.cancel();
      rethrow;
    } on _ResponseOverflow {
      throw const ApiException(502, 'response_too_large', 'The server sent an answer that is too large');
    }
    return http.Response.bytes(bytes, streamed.statusCode, headers: streamed.headers);
  } on ApiException {
    rethrow;
  } on TimeoutException {
    throw const ApiException(null, 'timeout', 'No answer from the server (timeout)');
  } on SocketException catch (e) {
    throw ApiException(null, 'offline', 'No connection (${e.message})');
  } on http.ClientException catch (e) {
    throw ApiException(null, 'offline', 'No connection (${e.message})');
  } on HandshakeException {
    throw const ApiException(null, 'tls', 'Secure connection failed');
  } on IOException catch (e) {
    throw ApiException(null, 'offline', 'No connection ($e)');
  }
}

class HttpFriendsApi implements FriendsApiV2, LiftSpeedApi {
  final http.Client _client;
  final Duration timeout;
  final String userAgent;

  HttpFriendsApi({http.Client? client, this.timeout = const Duration(seconds: 12), this.userAgent = 'SkiTracker/1.0'})
      : _client = client ?? http.Client();

  Future<http.Response> _raw(
    String method,
    String url, {
    Map<String, dynamic>? body,
    String? groupToken,
    String? memberSecret,
  }) async {
    final Uri uri;
    try {
      uri = validateServerUri(url);
    } on FormatException {
      throw const ApiException(400, 'bad_url', 'The server address is not a valid URL');
    }
    final req = http.Request(method, uri);
    req.headers['User-Agent'] = userAgent;
    req.headers['Accept'] = 'application/json';
    if (groupToken != null) req.headers['Authorization'] = 'Bearer $groupToken';
    if (memberSecret != null) req.headers['X-Member-Secret'] = memberSecret;
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    return sendBoundedRequest(_client, req, limit: timeout, maxBytes: maxJsonResponseBytes);
  }

  static Map<String, dynamic>? _decodeJson(http.Response res) {
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static ApiException _failure(http.Response res, Map<String, dynamic>? json) {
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
    String? groupToken,
    String? memberSecret,
  }) async {
    final res = await _raw(method, url, body: body, groupToken: groupToken, memberSecret: memberSecret);
    final json = _decodeJson(res);
    if (res.statusCode >= 200 && res.statusCode < 300 && json != null) return json;
    throw _failure(res, json);
  }

  Future<void> _sendVoid(
    String method,
    String url, {
    Map<String, dynamic>? body,
    String? groupToken,
    String? memberSecret,
  }) async {
    final res = await _raw(method, url, body: body, groupToken: groupToken, memberSecret: memberSecret);
    if (res.statusCode == 204 || (res.statusCode >= 200 && res.statusCode < 300)) return;
    throw _failure(res, _decodeJson(res));
  }

  GroupCredentials _creds(String serverUrl, Map<String, dynamic> j) {
    final c = GroupCredentials.fromJson({...j, 'serverUrl': serverUrl});
    if (c == null) throw const ApiException(502, 'bad_response', 'The server sent an incomplete answer');
    return c;
  }

  String _groupUrl(GroupCredentials c) => '${c.serverUrl}/api/groups/${Uri.encodeComponent(c.code)}';

  @override
  Future<GroupCredentials> createGroup({required String serverUrl, required String name, String? groupName}) async {
    final base = normaliseServerUrl(serverUrl);
    final j = await _send('POST', '$base/api/groups', body: {
      'name': name,
      if (groupName != null && groupName.trim().isNotEmpty) 'groupName': groupName.trim(),
    });
    return _creds(base, j);
  }

  @override
  Future<GroupCredentials> joinGroup({required String serverUrl, required String code, required String name}) async {
    final base = normaliseServerUrl(serverUrl);
    final j = await _send('POST', '$base/api/groups/join', body: {'code': code, 'name': name});
    return _creds(base, j);
  }

  String _memberUrl(GroupCredentials c) => '${_groupUrl(c)}/members/${Uri.encodeComponent(c.memberId)}';

  /// A request made as this member; every such answer is a member list.
  Future<MembersSnapshot> _asMember(String method, GroupCredentials c, String tail, [Map<String, dynamic>? body]) async {
    final j = await _send(method, '${_memberUrl(c)}$tail',
        body: body, groupToken: c.groupToken, memberSecret: c.memberSecret);
    return MembersSnapshot.fromJson(j);
  }

  @override
  Future<MembersSnapshot> postPositions(GroupCredentials c, List<SharedPosition> positions, {SharedDayStats? stats}) =>
      _asMember('POST', c, '/positions', {
        'positions': [for (final p in positions) p.toJson()],
        if (stats != null) 'stats': stats.toJson(),
      });

  @override
  Future<MembersSnapshot> getMembers(GroupCredentials c, {bool trail = false, int? trailSince}) async {
    final query = !trail ? '' : (trailSince == null ? '?trail=1' : '?trail=1&trailSince=$trailSince');
    final j = await _send('GET', '${_groupUrl(c)}/members$query', groupToken: c.groupToken);
    return MembersSnapshot.fromJson(j);
  }

  @override
  Future<MembersSnapshot> setMeetup(
    GroupCredentials c, {
    required double lat,
    required double lon,
    String? label,
    int? time,
  }) =>
      _asMember('PUT', c, '/meetup', {
        'lat': lat,
        'lon': lon,
        if (label != null && label.trim().isNotEmpty) 'label': label.trim(),
        'time': ?time,
      });

  @override
  Future<MembersSnapshot> clearMeetup(GroupCredentials c) => _asMember('DELETE', c, '/meetup');

  @override
  Future<MembersSnapshot> setStatus(GroupCredentials c, String text, {int? ttlMinutes}) =>
      _asMember('PUT', c, '/status', {'text': text, 'ttlMin': ?ttlMinutes});

  @override
  Future<MembersSnapshot> clearStatus(GroupCredentials c) => _asMember('DELETE', c, '/status');

  @override
  Future<MembersSnapshot> renameGroup(GroupCredentials c, String name) =>
      _asMember('PUT', c, '/groupname', {'groupName': name.trim()});

  @override
  Future<MembersSnapshot> putStats(GroupCredentials c, SharedDayStats stats) =>
      _asMember('PUT', c, '/stats', {'stats': stats.toJson()});

  @override
  Future<void> rename(GroupCredentials c, String name) async {
    await _sendVoid('PATCH', _memberUrl(c), body: {'name': name}, groupToken: c.groupToken, memberSecret: c.memberSecret);
  }

  @override
  Future<void> leave(GroupCredentials c) async {
    await _sendVoid('DELETE', _memberUrl(c), groupToken: c.groupToken, memberSecret: c.memberSecret);
  }

  @override
  Future<void> postLiftSpeeds(GroupCredentials c, List<({int wayId, double speed})> rides) async {
    final valid = [
      for (final r in rides)
        if (r.speed.isFinite && r.speed > 0) {'id': r.wayId, 'v': (r.speed * 100).round() / 100},
    ];
    if (valid.isEmpty) return;
    await _sendVoid('POST', '${_memberUrl(c)}/liftspeeds',
        body: {'rides': valid},
        groupToken: c.groupToken,
        memberSecret: c.memberSecret);
  }

  @override
  Future<({int serverTime, Map<int, ({double v, int n})> lifts})> getLiftSpeeds(GroupCredentials c, {int since = 0}) async {
    final j = await _send('GET', '${_groupUrl(c)}/liftspeeds${since > 0 ? '?since=$since' : ''}', groupToken: c.groupToken);
    final out = <int, ({double v, int n})>{};
    final l = j['lifts'];
    if (l is List) {
      for (final x in l) {
        if (x is List && x.length >= 3 && x[0] is int && x[1] is num && x[2] is num) {
          out[x[0] as int] = (v: (x[1] as num).toDouble(), n: (x[2] as num).toInt());
        }
      }
    }
    final t = j['serverTime'];
    return (serverTime: t is num ? t.toInt() : 0, lifts: out);
  }

  void close() => _client.close();
}
