import 'dart:convert';
import 'dart:io' show ZLibDecoder, gzip;
import 'dart:typed_data';

import '../day_import.dart';
import '../gpx_import.dart';
import '../track_point.dart';
import 'models.dart';

/// Hard ceiling on uncompressed XML bytes accepted from a backed-up day file.
const int maxUncompressedDayBytes = 25 * 1024 * 1024;

final class _DecompressOverflow implements Exception {
  const _DecompressOverflow();
}

final class _BoundedBytesSink implements Sink<List<int>> {
  final int maxBytes;
  final BytesBuilder builder = BytesBuilder(copy: false);
  int total = 0;

  _BoundedBytesSink(this.maxBytes);

  @override
  void add(List<int> data) {
    total += data.length;
    if (total > maxBytes) throw const _DecompressOverflow();
    builder.add(data);
  }

  @override
  void close() {}
}

/// Decompresses gzip bytes with a hard output limit [maxBytes].
Uint8List _gunzipBounded(List<int> bytes, int maxBytes) {
  final sink = _BoundedBytesSink(maxBytes);
  final decoder = ZLibDecoder(gzip: true).startChunkedConversion(sink);
  const chunk = 64 * 1024;
  for (var offset = 0; offset < bytes.length; offset += chunk) {
    final end = offset + chunk < bytes.length ? offset + chunk : bytes.length;
    decoder.add(bytes.sublist(offset, end));
  }
  decoder.close();
  return sink.builder.takeBytes();
}

/// A day's GPX export as the server stores it: gzipped.
Uint8List packDayFile(String gpx) => Uint8List.fromList(gzip.encode(utf8.encode(gpx)));

/// The recordings in a downloaded day file, as the importer takes them: one
/// list of fixes per recording, only those the database can hold.
///
/// Throws a [FormatException] when the bytes are not a gzipped GPX file or
/// expand past [maxUncompressedDayBytes].
List<List<TrackPoint>> unpackDayFile(List<int> bytes) {
  final Uint8List xml;
  try {
    xml = _gunzipBounded(bytes, maxUncompressedDayBytes);
  } on _DecompressOverflow {
    throw const FormatException('Day file is too large');
  } catch (_) {
    throw const FormatException('Not a gzip file');
  }
  return [
    for (final r in parseGpxBytes(xml).recordings)
      if (storableRecording(r) case final pts when pts.isNotEmpty) pts,
  ];
}

const _sha256K = <int>[
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
];

/// Lowercase hexadecimal SHA-256 digest of [bytes] (FIPS 180-4, pure Dart).
String sha256Hex(List<int> bytes) {
  int rotr(int x, int n) => ((x >>> n) | (x << (32 - n))) & 0xffffffff;

  final len = bytes.length;
  final paddedLen = ((len + 9 + 63) ~/ 64) * 64;
  final data = Uint8List(paddedLen);
  data.setRange(0, len, bytes);
  data[len] = 0x80;
  final bitLen = len * 8;
  final view = ByteData.sublistView(data);
  view.setUint32(paddedLen - 8, (bitLen ~/ 0x100000000) & 0xffffffff);
  view.setUint32(paddedLen - 4, bitLen & 0xffffffff);

  var h0 = 0x6a09e667, h1 = 0xbb67ae85, h2 = 0x3c6ef372, h3 = 0xa54ff53a;
  var h4 = 0x510e527f, h5 = 0x9b05688c, h6 = 0x1f83d9ab, h7 = 0x5be0cd19;
  final w = Uint32List(64);

  for (var offset = 0; offset < paddedLen; offset += 64) {
    for (var i = 0; i < 16; i++) {
      w[i] = view.getUint32(offset + i * 4);
    }
    for (var i = 16; i < 64; i++) {
      final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
      final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
    }
    var a = h0, b = h1, c = h2, d = h3, e = h4, f = h5, g = h6, h = h7;
    for (var i = 0; i < 64; i++) {
      final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      final ch = (e & f) ^ ((~e & 0xffffffff) & g);
      final temp1 = (h + s1 + ch + _sha256K[i] + w[i]) & 0xffffffff;
      final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = (s0 + maj) & 0xffffffff;
      h = g;
      g = f;
      f = e;
      e = (d + temp1) & 0xffffffff;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & 0xffffffff;
    }
    h0 = (h0 + a) & 0xffffffff;
    h1 = (h1 + b) & 0xffffffff;
    h2 = (h2 + c) & 0xffffffff;
    h3 = (h3 + d) & 0xffffffff;
    h4 = (h4 + e) & 0xffffffff;
    h5 = (h5 + f) & 0xffffffff;
    h6 = (h6 + g) & 0xffffffff;
    h7 = (h7 + h) & 0xffffffff;
  }

  final out = StringBuffer();
  for (final v in [h0, h1, h2, h3, h4, h5, h6, h7]) {
    out.write(v.toRadixString(16).padLeft(8, '0'));
  }
  return out.toString();
}

/// The fingerprint a day made of [recordings] has once stored.
String? fingerprintOf(List<List<TrackPoint>> recordings) {
  int n = 0, first = 0, last = 0;
  final breakTimes = <int>[];
  for (final r in recordings) {
    for (final (i, p) in r.indexed) {
      if (n == 0 || p.t < first) first = p.t;
      if (n == 0 || p.t > last) last = p.t;
      if (i > 0 && p.breakBefore) breakTimes.add(p.t);
      n++;
    }
  }
  return n == 0 ? null : dayFingerprint(points: n, firstTime: first, lastTime: last, breakTimes: breakTimes);
}

/// Whether a fix at [t] (epoch ms) can have been recorded on [day], wherever
/// in the world: a local day lies within a day and a half of its noon in UTC.
/// A file that claims a day its fixes are nowhere near is not that day.
bool fixBelongsToDay(int day, int t) {
  if (!isDayKey(day)) return false;
  final noon = DateTime.utc(day ~/ 10000, (day ~/ 100) % 100, day % 100, 12).millisecondsSinceEpoch;
  return (t - noon).abs() <= const Duration(hours: 36).inMilliseconds;
}
