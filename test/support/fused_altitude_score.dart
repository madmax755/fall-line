import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:skitracker/core/incremental_analyzer.dart';
import 'package:skitracker/core/lift_lines.dart';
import 'package:skitracker/core/motion_classifier.dart';
import 'package:skitracker/core/track_point.dart';

import 'baro_day.dart';

/// How a classification of a [BaroDay] compares with the truth.
class Score {
  double rms = 0, cabinRms = 0, maxErr = 0;
  double descentErr = 0, climbErr = 0, topErr = 0;
  int runs = 0, lifts = 0, flips = 0, maxAt = 0;
  double wrongS = 0, readoutRms = 0, readoutCabinMax = 0;

  String row(String name) =>
      '| $name | ${rms.toStringAsFixed(1)} | ${cabinRms.toStringAsFixed(1)} | '
      '${maxErr.toStringAsFixed(0)} @${maxAt}min |${descentErr.toStringAsFixed(0)} | ${climbErr.toStringAsFixed(0)} | '
      '${topErr.toStringAsFixed(0)} | $runs | $lifts | $flips | ${wrongS.toStringAsFixed(0)} | '
      '${readoutRms.toStringAsFixed(1)} | ${readoutCabinMax.toStringAsFixed(0)} |';
}

const _classifier = MotionClassifier();

Score score(
  BaroDay day,
  List<TrackPoint> pts, {
  LiftLines? lines,
  bool rawReadout = false,
}) {
  final s = Score();
  final a = _classifier.analyze(pts, lines: lines);
  double se = 0, sc = 0;
  int n = 0, nc = 0;
  for (int i = 0; i < a.points.length; i++) {
    final e = a.altitude[i] - day.trueAt(a.points[i].t);
    se += e * e;
    n++;
    if (e.abs() > s.maxErr) {
      s.maxAt = (a.points[i].t - a.points.first.t) ~/ 60000;
    }
    s.maxErr = math.max(s.maxErr, e.abs());
    if (day.truthAt(a.points[i].t) == Activity.lift) {
      sc += e * e;
      nc++;
    }
  }
  s.rms = math.sqrt(se / n);
  s.cabinRms = math.sqrt(sc / math.max(1, nc));
  s.descentErr = a.stats.verticalDescentM - day.descentM;
  s.climbErr = a.stats.liftVerticalM - day.climbM;
  s.topErr = a.stats.maxAltitudeM - day.maxAltM;
  s.runs = a.stats.runCount;
  s.lifts = a.stats.liftCount;

  // Live, as on the phone: an update every few fixes.
  final inc = IncrementalAnalyzer(lines: lines);
  Activity? prev;
  int prevPhaseChange = 0;
  Activity? prevTruth;
  double ro = 0;
  int nro = 0;
  for (int i = 0; i < pts.length; i++) {
    inc.add(pts[i]);
    if (i % 3 != 0 && i != pts.length - 1) {
      continue;
    }
    final live = inc.update();
    final t = pts[i].t;
    final truth = day.truthAt(t);
    if (truth != prevTruth) {
      prevPhaseChange = t;
    }
    prevTruth = truth;
    final act = live.liveActivity(t);
    final settled = t - prevPhaseChange > 45000;
    if (prev != null && act != prev && settled) {
      s.flips++;
    }
    // Skiing and idle are told apart by speed alone; what matters here is
    // lift or not.
    if (settled && (act == Activity.lift) != (truth == Activity.lift)) {
      s.wrongS += 3;
    }
    prev = act;
    final shown = rawReadout ? pts[i].alt : live.altitude.last;
    final e = shown - day.trueAt(t);
    ro += e * e;
    nro++;
    if (truth == Activity.lift) {
      s.readoutCabinMax = math.max(s.readoutCabinMax, e.abs());
    }
  }
  s.readoutRms = math.sqrt(ro / nro);
  return s;
}

/// Score one barometer scenario and apply the same checks as the old
/// combined "before and after" table.
void checkBaroScenario(String name, BaroDay day, {required bool fullDay}) {
  final table = StringBuffer()
    ..writeln(
      '| scenario | RMS m | lift RMS m | max err m | descent err m | climb err m | top err m | runs | lifts '
      '| live flips | live wrong s | readout RMS m | readout lift max m |',
    )
    ..writeln('|---|---|---|---|---|---|---|---|---|---|---|---|---|');
  final lines = LiftLines(day.lines);
  table.writeln(
    '| **$name**: ${day.runs} runs, ${day.lifts} lifts, '
    '${day.descentM.round()} m down, ${day.climbM.round()} m up | | | | | | | | | | | | |',
  );
  final floor = score(day, day.perfect, lines: lines, rawReadout: true);
  final gps = score(day, day.withoutPressure, rawReadout: true);
  final baro = score(day, day.points);
  final gpsMap = score(
    day,
    day.withoutPressure,
    lines: lines,
    rawReadout: true,
  );
  final baroMap = score(day, day.points, lines: lines);
  table
    ..writeln(floor.row('true altitude, lift map (floor)'))
    ..writeln(gps.row('GPS only (before)'))
    ..writeln(baro.row('barometer + GPS'))
    ..writeln(gpsMap.row('GPS only, lift map'))
    ..writeln(baroMap.row('barometer + GPS, lift map'));
  // ignore: avoid_print
  print(table);
  final why = '$name\n$table';
  expect(baro.rms, lessThanOrEqualTo(gps.rms + 0.5), reason: why);
  expect(baro.flips, lessThanOrEqualTo(gps.flips), reason: why);
  expect(baroMap.flips, lessThanOrEqualTo(gpsMap.flips), reason: why);
  expect(baroMap.lifts, day.lifts, reason: why);
  expect(baroMap.runs, day.runs, reason: why);
  expect(
    (baroMap.descentErr - floor.descentErr).abs(),
    lessThan(day.descentM * 0.03),
    reason: why,
  );
  expect(baroMap.climbErr.abs(), lessThan(day.climbM * 0.03), reason: why);
  if (!fullDay) return;
  expect(baro.rms, lessThan(math.min(6.0, gps.rms)), reason: why);
  expect(baro.cabinRms, lessThan(10), reason: why);
  expect(baro.lifts, day.lifts, reason: why);
  expect(baro.runs, day.runs, reason: why);
  expect(
    (baro.descentErr - floor.descentErr).abs(),
    lessThan(day.descentM * 0.03),
    reason: why,
  );
  expect(baro.climbErr.abs(), lessThan(day.climbM * 0.03), reason: why);
  expect(baroMap.flips, 0, reason: why);
  expect(baro.readoutCabinMax, lessThan(30), reason: why);
}
