import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'format.dart';
import 'gpx_import.dart';
import 'motion_classifier.dart';
import 'track_point.dart';

/// What is stored of one recording on one day.
class StoredSpan {
  final int sessionId;
  final int firstTime;
  final int lastTime;
  final int pointCount;

  /// The recording is still running.
  final bool active;

  /// Editing a day must never change part of a recording on another date.
  final bool otherDays;
  const StoredSpan(this.sessionId, this.firstTime, this.lastTime, this.pointCount,
      {this.active = false, this.otherDays = false});

  bool get editable => !active && !otherDays;
  bool get canTrim => editable && pointCount > 2 && firstTime < lastTime;
  bool canMergeWith(StoredSpan next) =>
      editable && next.editable && sessionId != next.sessionId && lastTime < next.firstTime;
}

/// Whether the part of an imported file that falls on one day can be stored.
enum ImportDayStatus {
  /// Nothing in the way.
  ok,

  /// Its time range touches a recording already stored on that day (which is
  /// also what importing the same file a second time looks like).
  alreadyStored,

  /// The day is being recorded right now.
  recordingNow,
}

/// A fix the database can hold: its altitude column takes no "unknown".
bool isStorable(TrackPoint p) => p.alt.isFinite && p.lat.isFinite && p.lon.isFinite;

/// Filter before storage and fingerprinting. Carry a break forward if the
/// first fix after it was unusable. Never start a recording with a break.
List<TrackPoint> storableRecording(List<TrackPoint> raw) {
  final kept = <TrackPoint>[];
  bool pending = false;
  for (final p in inTimeOrder(raw)) {
    if (p.breakBefore) pending = true;
    if (!isStorable(p)) continue;
    kept.add(p.withBreak(pending && kept.isNotEmpty));
    pending = false;
  }
  return kept;
}

/// [points] grouped by the local day they fall on (as the recorder stores
/// them), or in [utcOffset] when provided, days and fixes in time order.
Map<int, List<TrackPoint>> splitByDay(List<TrackPoint> points, {Duration? utcOffset}) {
  final out = <int, List<TrackPoint>>{};
  for (final p in points) {
    final dt = utcOffset == null
        ? DateTime.fromMillisecondsSinceEpoch(p.t)
        : DateTime.fromMillisecondsSinceEpoch(p.t, isUtc: true).add(utcOffset);
    (out[dayKey(dt)] ??= []).add(p);
  }
  return out;
}

/// The one rule of importing: never on top of what is already there.
///
/// [parts] are the stretches of the file on [day] (one per recording in it),
/// [stored] what the database has on that day, and [activeStarts] the start
/// times of recordings still running.
ImportDayStatus importDayStatus({
  required int day,
  required Iterable<List<TrackPoint>> parts,
  required List<StoredSpan> stored,
  List<int> activeStarts = const [],
}) {
  final ranges = [
    for (final p in parts)
      if (p.isNotEmpty) (first: p.first.t, last: p.last.t),
  ];
  if (stored.any((s) => s.active)) return ImportDayStatus.recordingNow;
  for (final start in activeStarts) {
    // A recording that has no fix on this day yet, or began before it.
    if (dayKey(DateTime.fromMillisecondsSinceEpoch(start)) == day || ranges.any((r) => r.last >= start)) {
      return ImportDayStatus.recordingNow;
    }
  }
  for (final r in ranges) {
    if (stored.any((s) => r.first <= s.lastTime && s.firstTime <= r.last)) return ImportDayStatus.alreadyStored;
  }
  return ImportDayStatus.ok;
}

/// One day of an imported file, as shown before anything is written.
class ImportDay {
  final int day;
  final int points;
  final int firstTime;
  final int lastTime;

  /// The day's part of the file classified as the app would classify it.
  final DayStats stats;

  /// Set when the import is planned against what is stored.
  ImportDayStatus status = ImportDayStatus.ok;

  /// The stored recording in the way, when there is one.
  StoredSpan? clash;

  ImportDay({required this.day, required this.points, required this.firstTime, required this.lastTime, required this.stats});

  int get durationMs => lastTime - firstTime;

  /// The recording in the way is this very stretch: the file was imported before.
  bool get isDuplicate {
    final c = clash;
    return c != null && c.firstTime == firstTime && c.lastTime == lastTime;
  }
}

/// A GPX file read for import: either a reason why none of it can be used,
/// or its recordings and what they amount to day by day.
class ImportFile {
  final String name;

  /// Why nothing in this file can be imported; null when it can.
  final String? rejection;

  /// Things the user should know that do not stop the import.
  final List<String> notes;

  /// The fixes to store, one list per recording, in time order.
  final List<List<TrackPoint>> recordings;
  final List<ImportDay> days;

  /// UTC offset declared by the GPX timestamps, if any.
  final Duration? utcOffset;

  const ImportFile({
    required this.name,
    this.rejection,
    this.notes = const [],
    this.recordings = const [],
    this.days = const [],
    this.utcOffset,
  });

  const ImportFile.rejected(this.name, String this.rejection)
      : notes = const [],
        recordings = const [],
        days = const [],
        utcOffset = null;

  bool get isRejected => rejection != null;

  Iterable<ImportDay> get importable => days.where((d) => d.status == ImportDayStatus.ok);
}

/// Fewer usable fixes than this is not a recording worth a day in History.
const int minImportFixes = 20;

bool _isZip(List<int> b) => b.length > 3 && b[0] == 0x50 && b[1] == 0x4B && b[2] == 0x03 && b[3] == 0x04;

String _baseName(String path) => path.split(RegExp(r'[/\\]')).last;

const int _maxZipEntries = 1000;
const int _maxZipGpxEntries = 500;
const int _maxZipEntryBytes = 50 * 1024 * 1024;
const int _maxZipTotalBytes = 200 * 1024 * 1024;
const int _maxZipCompressionRatio = 100;
const int _zipRatioCheckFloorBytes = 1024 * 1024;

class _ZipLimitException implements Exception {
  const _ZipLimitException();
}

class _BoundedOutputStream extends OutputMemoryStream {
  final int maxBytes;
  final int compressedSize;

  _BoundedOutputStream({required this.maxBytes, required this.compressedSize});

  void _checkTotal(int projected) {
    if (projected > maxBytes) throw const _ZipLimitException();
    if (compressedSize > 0 &&
        projected > _zipRatioCheckFloorBytes &&
        projected > compressedSize * _maxZipCompressionRatio) {
      throw const _ZipLimitException();
    }
  }

  @override
  void reserve(int total) {
    _checkTotal(total);
    super.reserve(total);
  }

  @override
  void writeByte(int value) {
    _checkTotal(length + 1);
    super.writeByte(value);
  }

  @override
  void writeBytes(List<int> bytes, {int? length}) {
    final added = length ?? bytes.length;
    _checkTotal(this.length + added);
    super.writeBytes(bytes, length: length);
  }

  @override
  void writeRange(Uint8List bytes, int start, int end) {
    _checkTotal(length + (end - start));
    super.writeRange(bytes, start, end);
  }

  @override
  void writeStream(InputStream stream) {
    _checkTotal(length + stream.length);
    super.writeStream(stream);
  }

  @override
  void writeBackReference(int distance, int count) {
    _checkTotal(length + count);
    super.writeBackReference(distance, count);
  }
}

/// Read a picked file: a GPX file, or a zip of them (this app's "Export all
/// days", where everything that is not a `.gpx` is ignored). Never throws:
/// what cannot be read comes back rejected, with the reason.
List<ImportFile> readImport(String name, List<int> bytes, {MotionClassifier classifier = const MotionClassifier()}) {
  if (!_isZip(bytes)) return [readImportFile(name, bytes, classifier: classifier)];
  try {
    final archive = ZipDecoder().decodeBytes(bytes);
    if (archive.files.length > _maxZipEntries) {
      return [ImportFile.rejected(name, 'This zip file has too many entries')];
    }
    final out = <ImportFile>[];
    int totalBytes = 0;
    for (final entry in archive.files) {
      if (!entry.isFile || !entry.name.toLowerCase().endsWith('.gpx')) continue;
      if (out.length >= _maxZipGpxEntries) {
        return [ImportFile.rejected(name, 'This zip file has too many GPX files')];
      }
      final remaining = _maxZipTotalBytes - totalBytes;
      final limit = remaining < _maxZipEntryBytes ? remaining : _maxZipEntryBytes;
      final raw = entry.rawContent;
      final compressedSize = raw is ZipFile ? raw.compressedSize : 0;
      if (entry.size > limit) {
        return [ImportFile.rejected(name, 'This zip file is too large when unpacked')];
      }
      final output = _BoundedOutputStream(maxBytes: limit, compressedSize: compressedSize);
      try {
        entry.writeContent(output);
      } on _ZipLimitException {
        return [ImportFile.rejected(name, 'This zip file is too large when unpacked')];
      }
      final Uint8List data = output.getBytes();
      totalBytes += data.length;
      out.add(readImportFile(_baseName(entry.name), data, classifier: classifier));
    }
    if (out.isEmpty) return [ImportFile.rejected(name, 'No GPX files in this zip')];
    return out..sort((a, b) => a.name.compareTo(b.name));
  } catch (_) {
    return [ImportFile.rejected(name, 'This zip file is damaged')];
  }
}

/// Read one GPX file for import. Never throws.
ImportFile readImportFile(String name, List<int> bytes, {MotionClassifier classifier = const MotionClassifier()}) {
  final GpxImport gpx;
  try {
    gpx = parseGpxBytes(bytes);
  } on FormatException {
    return ImportFile.rejected(name, 'Not a GPX file');
  } catch (_) {
    return ImportFile.rejected(name, 'Could not be read');
  }
  if (gpx.pointsInFile == 0) {
    return ImportFile.rejected(name, 'No track in this file (it may hold only waypoints or a route)');
  }
  if (gpx.pointCount == 0) {
    return ImportFile.rejected(
        name,
        gpx.droppedNoTime > 0
            ? 'No timestamps: without the time of each point, runs and speeds cannot be worked out'
            : 'No usable positions');
  }
  if (gpx.missingElevation == gpx.pointCount) {
    return ImportFile.rejected(name, 'No elevation: without the height of each point there is no vertical to count');
  }

  final recordings = <List<TrackPoint>>[];
  for (final r in gpx.recordings) {
    final pts = storableRecording(r);
    if (pts.isNotEmpty) recordings.add(pts);
  }
  final usable = recordings.fold<int>(0, (n, r) => n + r.length);
  if (usable < minImportFixes) {
    return ImportFile.rejected(name, 'Too short: only $usable usable ${usable == 1 ? 'point' : 'points'}');
  }

  // Day by day, each recording's stretch classified on its own, as stored
  // days are.
  final parts = <int, List<List<TrackPoint>>>{};
  for (final r in recordings) {
    splitByDay(r, utcOffset: gpx.utcOffset).forEach((day, pts) => (parts[day] ??= []).add(pts));
  }
  final days = <ImportDay>[];
  for (final day in parts.keys.toList()..sort()) {
    final list = parts[day]!;
    int first = list.first.first.t, last = list.first.last.t, n = 0;
    final stats = <DayStats>[];
    for (final pts in list) {
      if (pts.first.t < first) first = pts.first.t;
      if (pts.last.t > last) last = pts.last.t;
      n += pts.length;
      stats.addAll(continuousTracks(pts).map((part) => classifier.analyze(part).stats));
    }
    days.add(ImportDay(day: day, points: n, firstTime: first, lastTime: last, stats: DayStats.combine(stats)));
  }

  final notes = <String>[
    if (gpx.truncated) 'The file is cut off at the end; everything up to there is used',
    if (gpx.missingElevation > 0)
      '${gpx.missingElevation} ${gpx.missingElevation == 1 ? 'point' : 'points'} without elevation left out',
    if (gpx.droppedNoTime > 0) '${gpx.droppedNoTime} ${gpx.droppedNoTime == 1 ? 'point' : 'points'} without a time left out',
  ];
  return ImportFile(name: name, notes: notes, recordings: recordings, days: days, utcOffset: gpx.utcOffset);
}

/// Decide, for every day of every file, whether it can be stored: against
/// what the database has ([storedOn], asked once per day), against a
/// recording that is running ([activeStarts], and [liveDay] if the app knows
/// the day being recorded), and against the files earlier in the same batch
/// (the same file picked twice, or once on its own and once inside a zip).
Future<void> planImport(
  List<ImportFile> files, {
  required Future<List<StoredSpan>> Function(int day) storedOn,
  List<int> activeStarts = const [],
  int? liveDay,
}) async {
  final stored = <int, List<StoredSpan>>{};
  for (final file in files) {
    if (file.isRejected) continue;
    final parts = <int, List<List<TrackPoint>>>{};
    for (final r in file.recordings) {
      splitByDay(r, utcOffset: file.utcOffset).forEach((day, pts) => (parts[day] ??= []).add(pts));
    }
    for (final d in file.days) {
      final onDay = stored[d.day] ??= List.of(await storedOn(d.day));
      d.status = d.day == liveDay
          ? ImportDayStatus.recordingNow
          : importDayStatus(day: d.day, parts: parts[d.day] ?? const [], stored: onDay, activeStarts: activeStarts);
      d.clash = null;
      if (d.status == ImportDayStatus.alreadyStored) {
        final stretches = parts[d.day] ?? const <List<TrackPoint>>[];
        outer:
        for (final pts in stretches) {
          if (pts.isEmpty) continue;
          final first = pts.first.t, last = pts.last.t;
          for (final s in onDay) {
            if (first <= s.lastTime && s.firstTime <= last) {
              d.clash = s;
              break outer;
            }
          }
        }
      } else if (d.status == ImportDayStatus.ok) {
        // Later files in this batch see it as stored.
        for (final pts in parts[d.day] ?? const <List<TrackPoint>>[]) {
          onDay.add(StoredSpan(-1, pts.first.t, pts.last.t, pts.length));
        }
      }
    }
  }
}
