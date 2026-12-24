import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:skitracker/core/day_import.dart';
import 'package:skitracker/core/day_profile.dart';
import 'package:skitracker/core/format.dart';
import 'package:skitracker/core/gpx.dart';
import 'package:skitracker/core/gnss_fix.dart';
import 'package:skitracker/core/gpx_import.dart';
import 'package:skitracker/core/motion_classifier.dart';
import 'package:skitracker/core/track_point.dart';
import 'package:skitracker/core/track_report.dart';
import 'package:skitracker/data/database.dart';
import 'package:skitracker/data/settings.dart';
import 'package:skitracker/services/export.dart';
import 'package:skitracker/services/tracking_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/synthetic_day.dart';

void main() {
  sqfliteFfiInit();
  final morning = DateTime(2026, 12, 24, 9);
  final day = dayKey(morning);
  final afternoon = DateTime(2026, 12, 24, 13);
  late AppDatabase db;
  late TrackingService tracking;

  setUp(() async {
    db = AppDatabase();
    await db.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    tracking = TrackingService(db, AppSettings());
  });
  tearDown(() async {
    tracking.dispose();
    await db.close();
  });

  List<TrackPoint> ride(DateTime start) =>
      (SyntheticDayGenerator(start: start, noise: false)
            ..lift(gainM: 180, speed: 5, vertRate: 1.5)
            ..ski(dropM: 160, speed: 11))
          .points;

  Future<List<StoredSpan>> spans() => db.recordingSpans(day);

  test('merge in time order, keep raw fixes and classify both sides of lunch independently', () async {
    final am = ride(morning), pm = ride(afternoon);
    await db.importRecordings([pm, am]); // The earlier recording has the higher id.
    final pair = await spans();
    final before = await tracking.analyseDay(day);
    expect(before.stats.runCount, 2);
    expect(before.stats.liftCount, 2);
    await db.setSessionAltOffset(pair.first.sessionId, 25);
    await db.setSessionAltOffset(pair.last.sessionId, 30);
    await db.insertGnssFix(
      pair.last.sessionId,
      GnssFix(source: GnssSource.gps, t: pm.first.t, receivedAt: pm.first.t, lat: 45, lon: 6),
    );
    expect(await db.mergeRecordings(day, pair.first, pair.last), isTrue);
    expect((await db.listDays()).single.stats, isNull, reason: 'same point count, stale summary');
    final track = (await db.tracksForDay(day)).single;
    expect(track.points.map((p) => p.t), [...am, ...pm].map((p) => p.t));
    expect(track.points.where((p) => p.breakBefore).single.t, pm.first.t);
    expect((await db.gnssFixesForSession(track.sessionId)).single.t, pm.first.t);
    expect(await db.altOffsetOfSession(track.sessionId), isNull);
    expect((await db.db.query('sessions')).single['ended_at'], pm.last.t);
    final after = await tracking.analyseDay(day);
    expect(after.stats.toJson(), before.stats.toJson());
    expect((await db.listDays()).single.stats!.toJson(), after.stats.toJson());
    final gap = DayProfile.of(after.sessions).spans.singleWhere((s) => s.kind == SpanKind.gap);
    expect((gap.startTime, gap.endTime), (am.last.t, pm.first.t));
    for (final s in [...after.runs, ...after.lifts]) {
      expect(s.endTime <= am.last.t || s.startTime >= pm.first.t, isTrue);
    }
    final deleted = await db.deleteSession(track.sessionId);
    await db.restoreDeleted(deleted!);
    expect((await tracking.analyseDay(day)).stats.toJson(), before.stats.toJson());
  });

  test('short breaks are hard boundaries, including repeated merges and trimming across a join', () async {
    final ski = (SyntheticDayGenerator(start: morning, noise: false)..ski(dropM: 600, speed: 10)).points;
    final pieces = [ski.sublist(0, 70), ski.sublist(70, 140), ski.sublist(140)];
    await db.importRecordings(pieces);
    final three = await spans();
    expect(await db.mergeRecordings(day, three.first, three.last), isFalse);
    expect(await db.mergeRecordings(day, three[1], three[2]), isTrue);
    final two = await spans();
    expect(await db.mergeRecordings(day, two.first, two.last), isTrue);
    expect((await tracking.analyseDay(day)).runs, hasLength(3));
    final gpx = (await buildDayGpx(db, day)).gpx;
    final parsed = parseGpx(gpx);
    expect(parsed.tracks.single.segments, hasLength(3));
    expect(TrackReport.of(parsed).runs, hasLength(3));
    expect(readImportFile('day.gpx', utf8.encode(gpx)).days.single.stats.runCount, 3);
    expect(await db.trimRecording(day, (await spans()).single, from: ski[70].t, to: ski[200].t), isTrue);
    final kept = (await db.tracksForDay(day)).single.points;
    expect(kept.first.breakBefore, isFalse);
    expect(kept.where((p) => p.breakBefore).single.t, ski[140].t);
    expect((await tracking.analyseDay(day)).runs, hasLength(2));
  });

  for (final (name, start, end) in [('start', true, false), ('end', false, true), ('both ends', true, true)]) {
    test('trim $name keeps inclusive bounds, updates raw receiver data and recomputes the whole day', () async {
      final ski = SyntheticDayGenerator(start: morning, noise: false, distanceFilterM: 0)
        ..lift(gainM: 180, speed: 5, vertRate: 1.5);
      final first = start ? ski.points.length : 0;
      ski.ski(dropM: 160, speed: 11);
      final runEnd = ski.points.length - 1;
      ski.lift(gainM: 180, speed: 5, vertRate: 1.5);
      final pts = ski.points, other = ride(afternoon);
      final last = end ? runEnd : pts.length - 1;
      await db.importRecordings([pts, other]);
      final original = (await spans()).first;
      final before = await tracking.analyseDay(day);
      for (final pt in [pts.first, pts[runEnd], pts.last]) {
        await db.insertGnssFix(
          original.sessionId,
          GnssFix(source: GnssSource.gps, t: pt.t, receivedAt: pt.t, lat: pt.lat, lon: pt.lon),
        );
      }
      final from = pts[first].t, to = pts[last].t;
      expect(await db.trimRecording(day, original, from: from, to: to), isTrue);
      expect((await db.listDays()).single.stats, isNull);
      final rows = await db.db.query('sessions', where: 'id = ?', whereArgs: [original.sessionId]);
      expect((rows.single['started_at'], rows.single['ended_at']), (from, to));
      final kept = pts.sublist(first, last + 1);
      expect((await db.pointsForSession(original.sessionId)).map((p) => p.t), kept.map((p) => p.t));
      expect((await db.gnssFixesForSession(original.sessionId)).length, 1 + (start ? 0 : 1) + (end ? 0 : 1));
      final after = await tracking.analyseDay(day);
      expect(after.stats.liftCount, lessThan(before.stats.liftCount));
      final expected = DayStats.combine([
        for (final p in [kept, other]) const MotionClassifier().analyze(p).stats,
      ]);
      expect(after.stats.toJson(), expected.toJson());
      expect((await db.listDays()).single.stats!.toJson(), expected.toJson());
    });
  }

  test('invalid, unchanged and stale trims and stale merges write nothing', () async {
    final pts = ride(morning);
    await db.importRecordings([pts, ride(afternoon)]);
    final pair = await spans();
    final span = pair.first;
    final a = span.firstTime, b = span.lastTime;
    for (final (from, to) in [(a, b), (a - 1, b), (a, b + 1), (a, a), (b, a), (a + 1, b)]) {
      expect(await db.trimRecording(day, span, from: from, to: to), isFalse);
    }
    expect((await spans()).first.pointCount, pts.length);
    expect(await db.trimRecording(day, span, from: a, to: pts[1].t), isTrue);
    expect(await db.trimRecording(day, span, from: a, to: pts[2].t), isFalse);
    expect(await db.mergeRecordings(day, span, pair.last), isFalse);
    expect((await spans()).first.pointCount, 2);
  });

  test('reject active sessions, recording started after preview, other days and overlapping times', () async {
    final am = ride(morning), pm = ride(afternoon);
    await db.importRecordings([am, pm]);
    final pair = await spans();
    final id = await db.createSession(afternoon.millisecondsSinceEpoch);
    Future<void> reject() async {
      expect(await db.mergeRecordings(day, pair.first, pair.last), isFalse);
      expect(await db.trimRecording(day, pair.first, from: am[1].t, to: am.last.t), isFalse);
    }

    await reject();
    await db.endSession(id, pm.last.t);
    await db.db.update('sessions', {'ended_at': null}, where: 'id = ?', whereArgs: [pair.first.sessionId]);
    await reject();
    await db.endSession(pair.first.sessionId, am.last.t);
    final tomorrow = ride(morning.add(const Duration(days: 1))).first;
    await db.insertPoint(pair.first.sessionId, tomorrow);
    await reject();
    expect((await spans()).first.otherDays, isTrue);
    await db.deleteDay(day + 1);
    await reject(); // The other day's fixes can still be restored.
    expect(await db.mergeRecordings(day, pair.last, pair.last), isFalse);
    expect(pair.last.canMergeWith(pair.first), isFalse);
    expect(pair.last.canMergeWith(StoredSpan(90, pm.last.t, pm.last.t + 1, 2)), isFalse);
    expect((await spans()).map((s) => s.pointCount), [am.length, pm.length]);
  });

  test('any open recording blocks both edits even with no points on this day', () async {
    final a = ride(morning);
    await db.importRecordings([a, ride(afternoon)]);
    final pair = await spans();
    for (final offset in [-1, 1]) {
      final time = morning.add(Duration(days: offset)).millisecondsSinceEpoch;
      final live = await db.createSession(time);
      expect(await db.mergeRecordings(day, pair.first, pair.last), isFalse);
      expect(await db.trimRecording(day, pair.first, from: a[1].t, to: a.last.t), isFalse);
      expect((await db.activeSession())!.id, live);
      await db.endSession(live, time);
    }
    expect((await spans()).first.pointCount, a.length);
  });

  test('restoring a recording inside a merged break keeps the sessions and their counts separate', () async {
    await db.importRecordings([ride(morning), ride(morning.add(const Duration(hours: 1))), ride(afternoon)]);
    final three = await spans();
    final deleted = await db.deleteSession(three[1].sessionId);
    expect(await db.mergeRecordings(day, three.first, three.last), isTrue);
    await db.restoreDeleted(deleted!);
    final result = await tracking.analyseDay(day);
    expect(result.recordings[three.first.sessionId]!.expand((a) => a.runs), hasLength(2));
    expect(result.recordings[three[1].sessionId]!.expand((a) => a.runs), hasLength(1));
    expect(result.sessions.map((a) => a.points.first.t), three.map((s) => s.firstTime));
    expect(result.stats.runCount, 3);
  });

  test('trim cannot leave only fixes the cleaner rejects', () async {
    final pts = ride(morning);
    await db.importRecordings([pts]);
    await db.db.update('points', {'accuracy': 200}, where: 't > ?', whereArgs: [pts.first.t]);
    final span = (await spans()).single;
    expect(await db.trimRecording(day, span, from: pts[1].t, to: pts.last.t), isFalse);
    expect((await spans()).single.pointCount, pts.length);
  });

  test('import preserves equal-time order, trim clears only the first of two equal-time breaks', () async {
    final t = morning.millisecondsSinceEpoch;
    final recording = [
      for (int i = 0; i < 60; i++)
        TrackPoint(t: t + (i == 0 ? 1000 : i ~/ 3), lat: 45, lon: 6, alt: 1000.0 + i, breakBefore: i == 3 || i == 4),
    ];
    await db.importRecordings([recording]);
    final span = (await spans()).single;
    expect(await db.trimRecording(day, span, from: t + 1, to: t + 2), isTrue);
    final points = await db.pointsForSession(span.sessionId);
    expect(points.map((p) => p.alt), [1003, 1004, 1005, 1006, 1007, 1008]);
    expect(points.where((p) => p.breakBefore).single.alt, 1004);
  });

  test('a foreign GPX segment boundary does not become a Fall Line break', () async {
    final points = ride(morning);
    final gpx = buildGpx([
      GpxTrack('Trip', [points.first, points[1].withBreak(true)]),
    ], creator: 'Other');
    final imported = parseGpx(gpx);
    expect(imported.tracks.single.segments, hasLength(2));
    await db.importRecordings(imported.recordings);
    expect((await db.tracksForDay(day)).single.points.any((p) => p.breakBefore), isFalse);
  });

  test('today reloads the edited stretches, including a cut that removes an entire stretch', () async {
    final now = DateTime.now();
    final date = DateTime(now.year, now.month, now.day, 9);
    final today = dayKey(date);
    final am = ride(date), pm = ride(date.add(const Duration(hours: 3)));
    await db.importRecordings([am, pm]);
    final pair = await db.recordingSpans(today);
    expect(await db.mergeRecordings(today, pair.first, pair.last), isTrue);
    await tracking.reloadToday();
    expect(tracking.todayAnalysis.stats.toJson(), (await tracking.analyseDay(today)).stats.toJson());
    expect(tracking.todayAnalysis.runs, hasLength(2));
    final span = (await db.recordingSpans(today)).single;
    expect(await db.trimRecording(today, span, from: pm.first.t, to: pm.last.t), isTrue);
    await tracking.reloadToday();
    expect(tracking.todayAnalysis.stats.toJson(), const MotionClassifier().analyze(pm).stats.toJson());
    expect((await db.listDays()).single.breakTimes, isEmpty);
  });

  test('a failed final write rolls back both edits including the break marker', () async {
    await db.importRecordings([ride(morning), ride(afternoon)]);
    final pair = await spans();
    await db.db.execute("CREATE TRIGGER fail BEFORE UPDATE ON sessions BEGIN SELECT RAISE(ABORT, 'failed'); END");
    await expectLater(db.mergeRecordings(day, pair.first, pair.last), throwsA(isA<DatabaseException>()));
    await expectLater(
      db.trimRecording(day, pair.first, from: pair.first.firstTime, to: ride(morning)[10].t),
      throwsA(isA<DatabaseException>()),
    );
    expect((await spans()).map((s) => s.pointCount), pair.map((s) => s.pointCount));
    expect((await db.listDays()).single.breakTimes, isEmpty);
  });
}
