import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:skitracker/core/format.dart' as format;
import 'package:skitracker/core/lift_lines.dart';
import 'package:skitracker/core/lift_progress.dart';
import 'package:skitracker/core/motion_classifier.dart';
import 'package:skitracker/core/recording_notice.dart';

import 'support/piste_fixture.dart';

void main() {
  const day = DayStats(runCount: 6, verticalDescentM: 4210, topSpeed: 26.2);
  final lifts = LiftLines(fixtureWays()).ways;
  final way = lifts.firstWhere((w) => w.name.isNotEmpty);
  final course = LiftCourse.build(way, 1, [way]);
  const now = 1000000;

  LiftProgress up({double done = 100, double? speed = 5, bool paused = false}) =>
      LiftProgress(course: course, doneM: done, atMs: now, speed: speed, paused: paused, climbedM: 40);

  tearDown(() => format.useMiles = false);

  test('on a lift: its name and when the top is reached', () {
    final p = up();
    final n = recordingNotice(day: day, activity: Activity.lift, nowMs: now, lift: p);
    final min = ((course.lengthM - 100) / 5 / 60).round();
    expect(n.title, min < 1 ? '${way.name} · top in <1 min' : '${way.name} · top in ~$min min');
    expect(n.text, '6 runs · ↓ 4,210 m · top 94.3 km/h');
    // The same progress a little later: less time left, nothing worked out anew.
    final later = recordingNotice(day: day, activity: Activity.lift, nowMs: p.arriveAt! - 5000, lift: p);
    expect(later.title, '${way.name} · at the top');
  });

  test('a lift that stands, a lift off the map', () {
    expect(recordingNotice(day: day, activity: Activity.lift, nowMs: now, lift: up(paused: true)).title, '${way.name} · stopped');
    expect(recordingNotice(day: day, activity: Activity.lift, nowMs: now, lift: up(speed: null)).title, '${way.name} · on the way up');
    expect(recordingNotice(day: day, activity: Activity.lift, nowMs: now).title, 'On a lift');
  });

  test('skiing shows whole current speed above the day totals, in the chosen units', () {
    const one = DayStats(runCount: 1, verticalDescentM: 412.6, topSpeed: 20);
    RecordingNotice skiing(double? speed) =>
        recordingNotice(day: one, activity: Activity.skiing, nowMs: now, runNumber: 1, speedMps: speed);
    expect(skiing(14.3).title, 'Skiing · run 1 · 51 km/h');
    expect(skiing(14.3).text, '1 run · ↓ 413 m · top 72.0 km/h');
    for (final speed in [null, 0.0, -1.0, double.nan, double.infinity, double.negativeInfinity]) {
      expect(skiing(speed).title, 'Skiing · run 1', reason: 'speed $speed');
    }
    format.useMiles = true;
    expect(skiing(14.3).title, 'Skiing · run 1 · 32 mph');
    expect(skiing(14.3).text, '1 run · ↓ 413 m · top 44.7 mph');
  });

  group('ongoing notification updates', () {
    RecordingNotice skiing(double speed) =>
        recordingNotice(day: day, activity: Activity.skiing, nowMs: now, runNumber: 6, speedMps: speed);
    final sent = <RecordingNotice>[];
    late RecordingNoticeUpdates updates;

    setUp(() {
      sent.clear();
      updates = RecordingNoticeUpdates((n) async {
        sent.add(n);
        return true;
      });
    });

    test('a tick just under ten seconds is due and duplicates do not restart the interval', () async {
      await updates.show(skiing(10), Duration.zero);
      await updates.show(skiing(11), const Duration(seconds: 5));
      await updates.show(skiing(12), const Duration(milliseconds: 9999));
      await updates.show(skiing(12), const Duration(seconds: 20));
      await updates.show(skiing(13), const Duration(seconds: 21));
      expect(sent, [skiing(10), skiing(12), skiing(13)]);
    });

    test('unit, activity and arrival changes bypass the numeric interval', () async {
      await updates.show(skiing(12), Duration.zero);
      format.useMiles = true;
      await updates.show(skiing(12), const Duration(seconds: 1));
      expect(sent.last.title, endsWith('27 mph'));
      final ride = up();
      final onLift = recordingNotice(day: day, activity: Activity.lift, nowMs: now, lift: ride);
      final arrived = recordingNotice(day: day, activity: Activity.lift, nowMs: ride.arriveAt!, lift: ride);
      await updates.show(onLift, const Duration(seconds: 5));
      await updates.show(arrived, const Duration(seconds: 10));
      final idle = recordingNotice(day: day, activity: Activity.idle, nowMs: now);
      await updates.show(idle, const Duration(seconds: 15));
      expect(sent.skip(2), [onLift, arrived, idle]);
    });

    test('failed writes back off and retry the same numbers', () async {
      updates = RecordingNoticeUpdates((notice) async {
        sent.add(notice);
        return sent.length > 1;
      });
      for (final seconds in [0, 5, 10, 20]) {
        await updates.show(skiing(10), Duration(seconds: seconds));
      }
      expect(sent, [skiing(10), skiing(10)]);
    });

    test('after a slow channel error only the newest pending stats are sent', () async {
      final writing = Completer<bool>();
      updates = RecordingNoticeUpdates((notice) async {
        sent.add(notice);
        return sent.length == 1 ? await writing.future : true;
      });
      final first = updates.show(skiing(10), Duration.zero);
      await Future<void>.delayed(Duration.zero);
      final second = updates.show(skiing(11), const Duration(seconds: 10));
      final latest = updates.show(skiing(12), const Duration(seconds: 20));
      writing.completeError(StateError('channel unavailable'));
      await Future.wait([first, second, latest]);
      expect(sent, [skiing(10), skiing(12)]);
    });

    test('stop drains the active write and skips queued and later updates', () async {
      final writing = Completer<bool>();
      updates = RecordingNoticeUpdates((notice) {
        sent.add(notice);
        return writing.future;
      });
      final first = updates.show(skiing(10), Duration.zero);
      await Future<void>.delayed(Duration.zero);
      final second = updates.show(skiing(11), const Duration(seconds: 10));
      final closed = updates.close();
      expect(sent, [skiing(10)]);
      writing.complete(true);
      await Future.wait([first, second, closed]);
      await updates.show(skiing(12), const Duration(seconds: 20));
      expect(sent, [skiing(10)]);
    });
  });

  test('skiing, and standing after a run, in the units the app is set to', () {
    expect(recordingNotice(day: day, activity: Activity.skiing, nowMs: now, runNumber: 7).title, 'Skiing · run 7');
    final run = Segment(
        type: SegmentType.run, startIndex: 0, endIndex: 9, startTime: 0, endTime: 400000, verticalDropM: 1068, movingMs: 391000, maxSpeed: 26.2);
    format.useMiles = true;
    final n = recordingNotice(day: day, activity: Activity.idle, nowMs: now, lastRun: run);
    expect(n.title, 'Last run · 1,068 m · 6:31 · 58.6 mph');
    expect(n.text, '6 runs · ↓ 4,210 m · top 58.6 mph');
  });

  test('nothing to say yet: the app\'s name and that it records', () {
    final n = recordingNotice(day: DayStats.empty, activity: Activity.idle, nowMs: now);
    expect(n.title, 'Fall Line');
    expect(n.text, 'Recording · 0 runs · ↓ 0 m');
  });
}
