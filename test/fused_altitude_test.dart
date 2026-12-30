import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:skitracker/core/fused_altitude.dart';
import 'package:skitracker/core/incremental_analyzer.dart';
import 'package:skitracker/core/lift_lines.dart';
import 'package:skitracker/core/motion_classifier.dart';
import 'package:skitracker/core/track_point.dart';

import 'support/analysis_digest.dart';
import 'support/baro_day.dart';
import 'support/real_lifts.dart';
import 'support/synthetic_day.dart';

void main() {
  const classifier = MotionClassifier();

  group('a recording without pressure', () {
    // Fingerprints of the analysis taken before the barometer was used: every
    // altitude and speed to the last bit, every segment, every total.
    // Day 3 and the resort days taken again at analysis version 5 (a reported
    // speed stuck at nothing gives way to the positions), still without pressure.
    // All taken again at analysis version 6: the speeds are smoothed over three
    // fixes instead of five; runs, lifts and altitudes are as they were.
    // And at version 7: a run ends where the queue for the next lift begins.
    // And at version 8: the speeds are along the slope and the fastest second
    // stands; altitudes, runs, lifts and their totals are as they were.
    const before = {
      'day 1': '2677:48d13d1315311e9c',
      'day 2': '2692:64cb8cdcd212cd43',
      'day 3': '2685:-59ac68edb916bee',
      'day 7': '2670:351a7189e892338e',
      'day 42': '2699:-d25ebcfa42d0fef',
      'resort 1': '10047:2de527581d8be2a7',
      'resort-inc 1': '10047:-107a9742f0f72d07',
      'resort 2': '10047:-5ae0399b8ba6a26d',
      'resort-inc 2': '10047:-426cdbcb29142ac0',
    };

    test('is classified exactly as before, altitude to the last bit', () {
      final now = <String, String>{};
      for (final seed in [1, 2, 3, 7, 42]) {
        now['day $seed'] = analysisDigest(
          classifier.analyze(SyntheticDayGenerator.fullDay(seed: seed).points),
        );
      }
      for (final seed in [1, 2]) {
        final day = ResortDay(seed: seed);
        now['resort $seed'] = analysisDigest(
          classifier.analyze(day.points, lines: LiftLines(day.ways)),
        );
        final inc = IncrementalAnalyzer(lines: LiftLines(day.ways));
        for (int i = 0; i < day.points.length; i++) {
          inc.add(day.points[i]);
          if (i % 25 == 0) inc.update();
        }
        now['resort-inc $seed'] = analysisDigest(inc.update());
      }
      expect(now, before);
    });

    test('keeps its GPS altitudes', () {
      final pts = SyntheticDayGenerator.fullDay(seed: 3).points;
      expect(fusedAltitude(pts), [for (final p in pts) p.alt]);
    });
  });

  group('AltitudeFusion', () {
    TrackPoint fix(int s, double alt, double hPa, {double acc = 5}) =>
        TrackPoint(
          t: s * 1000,
          lat: 45,
          lon: 6,
          alt: alt,
          accuracy: acc,
          pressure: hPa,
        );

    test('follows the pressure, not the GPS, from one fix to the next', () {
      final f = AltitudeFusion();
      // Standing at 1800 m with honest GPS, then the GPS jumps 60 m while
      // the pressure says nothing moved.
      final p =
          1013.25 * math.pow(1 - 0.0065 * 1800 / 288.15, 5.25588).toDouble();
      for (int s = 0; s < 300; s++) {
        f.add(fix(s, 1800 + (s.isEven ? 3 : -3), p));
      }
      expect(f.values.last, closeTo(1800, 2));
      for (int s = 300; s < 400; s++) {
        f.add(fix(s, 1860, p, acc: 30));
      }
      expect(f.values.last, closeTo(1800, 4));
    });

    test('a pressure that comes late, or goes missing, makes no step', () {
      final f = AltitudeFusion();
      final p =
          1013.25 * math.pow(1 - 0.0065 * 2000 / 288.15, 5.25588).toDouble();
      f.add(fix(0, 2010, -1));
      f.add(fix(1, 2010, -1));
      f.add(fix(2, 2010, p));
      expect(f.values, [2010, 2010, 2010]);
      for (int s = 3; s < 200; s++) {
        f.add(fix(s, 2000, p));
      }
      final before = f.values.last;
      f.add(fix(200, 2000, -1));
      expect(f.values.last, closeTo(before, 1e-9));
    });

    test('learns that the air is colder than standard', () {
      // 15 K colder: the standard atmosphere overstates every climb by ~5 %.
      final f = AltitudeFusion();
      double pAt(double h) =>
          1013.25 *
          math.pow(1 - 0.0065 * h / (288.15 - 15), 5.25588).toDouble();
      final r = math.Random(1);
      int s = 0;
      for (int lap = 0; lap < 6; lap++) {
        for (double h = 1800; h < 2700; h += 1.5) {
          f.add(fix(s++, h + (r.nextDouble() - 0.5) * 12, pAt(h)));
        }
        for (double h = 2700; h > 1800; h -= 3) {
          f.add(fix(s++, h + (r.nextDouble() - 0.5) * 12, pAt(h)));
        }
      }
      final up = <double>[];
      for (double h = 1800; h < 2700; h += 1.5) {
        up.add(f.add(fix(s++, h, pAt(h))));
      }
      expect(up.last - up.first, closeTo(900, 15));
    });
  });

  group('a day with the barometer', () {
    test('live equals a full re-classification, fix by fix', () {
      final day = BaroDay(seed: 6);
      final lines = LiftLines(day.lines);
      final inc = IncrementalAnalyzer(lines: lines);
      final pts = day.points;
      for (int i = 0; i < pts.length; i++) {
        inc.add(pts[i]);
        if (i % 41 == 0 || i == pts.length - 1) {
          final a = inc.update();
          if (i % 820 == 0 || i == pts.length - 1) {
            final full = classifier.analyze(
              pts.sublist(0, i + 1),
              lines: lines,
            );
            expect(a.segments.length, full.segments.length);
            expect(
              a.stats.verticalDescentM,
              closeTo(full.stats.verticalDescentM, 1e-6),
            );
            expect(
              a.stats.liftVerticalM,
              closeTo(full.stats.liftVerticalM, 1e-6),
            );
            for (int k = 0; k < full.altitude.length; k += 37) {
              expect(a.altitude[k], closeTo(full.altitude[k], 1e-9));
            }
          }
        }
      }
    });
  });
}
