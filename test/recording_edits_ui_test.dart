import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skitracker/core/day_import.dart';
import 'package:skitracker/core/format.dart';
import 'package:skitracker/core/motion_classifier.dart';
import 'package:skitracker/core/track_point.dart';
import 'package:skitracker/ui/day/recordings_sheet.dart';
import 'package:skitracker/ui/widgets.dart';

import 'shots/support.dart';
import 'support/synthetic_day.dart';
import 'support/track_scenarios.dart';

class _EditDb extends FakeDb {
  List<TrackPoint> points = SyntheticDayGenerator.fullDay(seed: 3).points;
  (int, int)? merged;
  (int, int)? trimmed;

  @override
  Future<List<TrackPoint>> pointsForSession(int sessionId, {int afterT = -1}) async => points;

  @override
  Future<bool> mergeRecordings(int day, StoredSpan first, StoredSpan second) async {
    merged = (first.sessionId, second.sessionId);
    return true;
  }

  @override
  Future<bool> trimRecording(int day, StoredSpan span, {required int from, required int to}) async {
    trimmed = (from, to);
    return true;
  }
}

void main() {
  late _EditDb db;
  bool? changed;

  Future<void> open(WidgetTester tester, {bool locked = false, bool sparse = false}) async {
    shotPhone(tester);
    db = _EditDb();
    if (sparse) db.points = [...db.points.take(10), ...db.points.sublist(db.points.length - 10)];
    changed = null;
    await makeTrackApp(tester, database: db, fonts: shotDir != null);
    final points = db.points;
    final last = points.last.t;
    db.spans = [StoredSpan(7, points.first.t, last, points.length), StoredSpan(8, last + 3600000, last + 3720000, 37)];
    await pumpShot(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              changed = await showRecordingsSheet(
                context,
                day: dayKey(points.first.time.toLocal()),
                sessions: [const MotionClassifier().analyze(points)],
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

  testWidgets('no edit controls on a day being recorded', (tester) async {
    await open(tester, locked: true);
    expect(find.text('Trim'), findsNothing);
    expect(find.text('Merge recordings'), findsNothing);
    expect(find.text('Stop recording to edit this day.'), findsOneWidget);
  });
}
