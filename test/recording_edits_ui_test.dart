import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skitracker/core/day_import.dart';
import 'package:skitracker/core/format.dart';
import 'package:skitracker/core/motion_classifier.dart';
import 'package:skitracker/core/track_point.dart';
import 'package:skitracker/ui/day/recording_time.dart';
import 'package:skitracker/ui/day/recordings_sheet.dart';
import 'package:skitracker/ui/widgets.dart';

import 'shots/support.dart';
import 'support/synthetic_day.dart';
import 'support/track_scenarios.dart';

class _EditDb extends FakeDb {
  List<TrackPoint> points = SyntheticDayGenerator.fullDay(seed: 3).points;
  bool accept = true;
  (int, int)? merged;
  (int, int)? trimmed;

  @override
  Future<List<TrackPoint>> pointsForSession(int sessionId, {int afterT = -1}) async => points;

  @override
  Future<bool> mergeRecordings(int day, StoredSpan first, StoredSpan second) async {
    merged = (first.sessionId, second.sessionId);
    return accept;
  }

  @override
  Future<bool> trimRecording(int day, StoredSpan span, {required int from, required int to}) async {
    trimmed = (from, to);
    return accept;
  }
}

void main() {
  test('recording labels distinguish both occurrences of the European fall-back hour', () {
    final first = DateTime.utc(2026, 10, 25, 0, 30).millisecondsSinceEpoch;
    final second = first + 3600000;
    for (final seconds in [false, true]) {
      expect(recordingTime(first, seconds: seconds), isNot(recordingTime(second, seconds: seconds)));
    }
  });

  late _EditDb db;
  bool? changed;

  Future<void> open(
    WidgetTester tester, {
    bool locked = false,
    bool sparse = false,
    bool narrow = false,
    List<TrackPoint>? fixes,
    List<TrackPoint>? inside,
    bool otherDays = false,
  }) async {
    shotPhone(tester, size: narrow ? const Size(320, 700) : const Size(412, 892));
    db = _EditDb();
    if (fixes != null) db.points = fixes;
    if (sparse) db.points = [...db.points.take(10), ...db.points.sublist(db.points.length - 10)];
    changed = null;
    await makeTrackApp(tester, database: db, fonts: shotDir != null);
    final points = db.points;
    final last = points.last.t;
    db.spans = [
      StoredSpan(7, points.first.t, last, points.length, otherDays: otherDays),
      if (inside == null)
        StoredSpan(8, last + 3600000, last + 3720000, 37)
      else
        StoredSpan(8, inside.first.t, inside.last.t, inside.length),
    ];
    await pumpShot(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              changed = await showRecordingsSheet(
                context,
                day: dayKey(points.first.time.toLocal()),
                recordings: {
                  7: [for (final part in continuousTracks(points)) const MotionClassifier().analyze(part)],
                  if (inside != null) 8: [const MotionClassifier().analyze(inside)],
                },
                recordingNow: locked,
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('merge identifies the pair, allows cancellation, then commits once', (tester) async {
    await open(tester);
    if (shotDir != null) await shot(tester, 'recording_edits');
    await tester.tap(find.text('Merge recordings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1h 00m gap'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(db.merged, isNull);
    await tester.tap(find.text('Merge recordings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Merge'));
    await tester.pumpAndSettle();
    expect(db.merged, (7, 8));
    expect(changed, isTrue);
  });

  testWidgets('trim previews new stats, confirms both endpoints and saves only after approval', (tester) async {
    await open(tester);
    await tester.tap(find.text('Trim').first);
    await tester.pumpAndSettle();
    final slider = find.byType(RangeSlider);
    final save = find.widgetWithText(PrimaryButton, 'Save trim');
    expect(tester.widget<PrimaryButton>(save).onPressed, isNull);
    final before = tester.widget<Text>(find.textContaining('m vertical')).data;
    final bounds = tester.getRect(slider);
    await tester.dragFrom(bounds.centerLeft + const Offset(18, 0), Offset(bounds.width * 0.18, 0));
    await tester.pump();
    await tester.dragFrom(tester.getRect(slider).centerRight - const Offset(18, 0), Offset(-bounds.width * 0.25, 0));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    final range = tester.widget<RangeSlider>(slider).values;
    final start = db.points.first.t;
    final kept = db.points
        .where((p) => p.t >= start + range.start.round() && p.t <= start + range.end.round())
        .toList();
    expect(kept.first.t, greaterThan(start));
    expect(kept.last.t, lessThan(db.points.last.t));
    expect(tester.widget<Text>(find.textContaining('m vertical')).data, isNot(before));
    if (shotDir != null) await shot(tester, 'trim_preview');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.textContaining('permanently remove'), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    expect(db.trimmed, isNull);
    await tester.tap(save);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Trim'));
    await tester.pumpAndSettle();
    expect(db.trimmed, (kept.first.t, kept.last.t));
    expect(changed, isTrue);
  });

  testWidgets('a selection entirely inside a gap cannot be saved', (tester) async {
    await open(tester, sparse: true);
    await tester.tap(find.text('Trim').first);
    await tester.pumpAndSettle();
    final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
    slider.onChanged!(RangeValues(slider.max * 0.25, slider.max * 0.75));
    await tester.pumpAndSettle();
    expect(find.text('Select a longer range'), findsOneWidget);
    expect(tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, 'Save trim')).onPressed, isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(db.trimmed, isNull);
  });

  testWidgets('merged summary excludes the break and a recording restored inside it', (tester) async {
    final t = DateTime(2026, 12, 24, 9).millisecondsSinceEpoch;
    List<TrackPoint> part(int start, {bool gap = false}) => [
      for (int i = 0; i <= 120; i++)
        TrackPoint(
          t: t + (start + i) * 1000,
          lat: 45 + i * 0.0001,
          lon: 6,
          alt: 2000.0 - i,
          speed: 11,
          breakBefore: gap && i == 0,
        ),
    ];
    await open(tester, fixes: [...part(0), ...part(3720, gap: true)], inside: part(600));
    expect(find.textContaining('4 min recorded · 2 runs'), findsOneWidget);
    expect(find.textContaining('2 min recorded · 1 run'), findsOneWidget);
    await tester.tap(find.text('Trim').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('4 min recorded  ·  2 runs'), findsOneWidget);
    final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
    slider.onChanged!(RangeValues(30000, slider.max - 30000));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.textContaining('3 min recorded  ·  2 runs'), findsOneWidget);
  });

  testWidgets('rejected fixes cannot be saved even with two distinct raw endpoints', (tester) async {
    final t = DateTime(2026, 12, 24, 9).millisecondsSinceEpoch;
    await open(
      tester,
      fixes: [
        for (int i = 0; i <= 10; i++)
          TrackPoint(t: t + i * 1000, lat: 45, lon: 6, alt: 1234, accuracy: i == 0 ? 5 : 200),
      ],
    );
    await tester.tap(find.text('Trim').first);
    await tester.pumpAndSettle();
    tester.widget<RangeSlider>(find.byType(RangeSlider)).onChanged!(const RangeValues(1000, 10000));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.textContaining('No usable GPS fixes'), findsOneWidget);
    expect(tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, 'Save trim')).onPressed, isNull);
  });

  testWidgets('multi-day recordings explain why trim and merge are unavailable', (tester) async {
    await open(tester, otherDays: true);
    expect(find.text('Spans multiple days'), findsOneWidget);
    expect(find.text('Trim'), findsOneWidget);
    expect(find.text('Merge recordings'), findsNothing);
  });

  testWidgets('stale points show inline feedback inside the open sheet', (tester) async {
    await open(tester);
    db.points = db.points.sublist(1);
    await tester.tap(find.text('Trim').first);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(InlineBanner), matching: find.textContaining('recording changed')),
      findsOneWidget,
    );
    expect(find.byType(RangeSlider), findsNothing);
  });

  for (final merge in [true, false]) {
    testWidgets('a rejected ${merge ? 'merge' : 'trim'} reports the conflict after dismissal', (tester) async {
      await open(tester);
      db.accept = false;
      if (merge) {
        await tester.tap(find.text('Merge recordings'));
      } else {
        await tester.tap(find.text('Trim').first);
        await tester.pumpAndSettle();
        final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
        slider.onChanged!(RangeValues(10000, slider.max));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save trim'));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, merge ? 'Merge' : 'Trim'));
      await tester.pumpAndSettle();
      expect(changed, isFalse);
      expect(find.textContaining('recording changed or is still running'), findsOneWidget);
    });
  }

  testWidgets('narrow phone with large type keeps controls below the times and trim reachable', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, narrow: true);
    final trim = find.text('Trim').first;
    expect(tester.getTopLeft(trim).dy, greaterThan(tester.getBottomLeft(find.textContaining('recorded ·').first).dy));
    if (shotDir != null) await shot(tester, 'recordings_large_text');
    await tester.ensureVisible(trim);
    await tester.pumpAndSettle();
    await tester.tap(trim);
    await tester.pumpAndSettle();
    expect(find.byType(RangeSlider), findsOneWidget);
    await tester.ensureVisible(find.text('Save trim'));
    await tester.pumpAndSettle();
    if (shotDir != null) await shot(tester, 'trim_large_text');
    expect(tester.takeException(), isNull);
  });

  testWidgets('no edit controls on a day being recorded', (tester) async {
    await open(tester, locked: true);
    expect(find.text('Trim'), findsNothing);
    expect(find.text('Merge recordings'), findsNothing);
    expect(find.text('Stop recording to edit this day.'), findsOneWidget);
  });
}
