import 'package:flutter_test/flutter_test.dart';
import 'package:skitracker/core/motion_classifier.dart';
import 'package:skitracker/core/track_point.dart';

import 'synthetic_day.dart';

void expectSameStats(DayStats a, DayStats b, {String? reason}) {
  expect(a.runCount, b.runCount, reason: reason);
  expect(a.liftCount, b.liftCount, reason: reason);
  expect(a.verticalDescentM, closeTo(b.verticalDescentM, 1e-6), reason: reason);
  expect(a.skiDistanceM, closeTo(b.skiDistanceM, 1e-6), reason: reason);
  expect(a.topSpeed, closeTo(b.topSpeed, 1e-9), reason: reason);
  expect(a.skiMs, b.skiMs, reason: reason);
  expect(a.liftMs, b.liftMs, reason: reason);
  expect(a.idleMs, b.idleMs, reason: reason);
  expect(a.maxAltitudeM, closeTo(b.maxAltitudeM, 1e-9), reason: reason);
  expect(a.minAltitudeM, closeTo(b.minAltitudeM, 1e-9), reason: reason);
  expect(a.liftVerticalM, closeTo(b.liftVerticalM, 1e-6), reason: reason);
  expect(a.liftDistanceM, closeTo(b.liftDistanceM, 1e-6), reason: reason);
  expect(a.firstTime, b.firstTime, reason: reason);
  expect(a.lastTime, b.lastTime, reason: reason);
  expect(a.pointCount, b.pointCount, reason: reason);
}

void expectSameAnalysis(
  TrackAnalysis inc,
  TrackAnalysis full, {
  String? reason,
}) {
  expectSameStats(inc.stats, full.stats, reason: reason);
  expect(inc.points.length, full.points.length, reason: reason);
  expect(inc.segments.length, full.segments.length, reason: reason);
  for (int i = 0; i < full.segments.length; i++) {
    final a = inc.segments[i], b = full.segments[i];
    expect(a.type, b.type, reason: reason);
    expect(a.startIndex, b.startIndex, reason: reason);
    expect(a.endIndex, b.endIndex, reason: reason);
    expect(a.name, b.name, reason: reason);
    expect(a.verticalDropM, closeTo(b.verticalDropM, 1e-6), reason: reason);
    expect(a.verticalGainM, closeTo(b.verticalGainM, 1e-6), reason: reason);
    expect(a.distanceM, closeTo(b.distanceM, 1e-6), reason: reason);
    expect(a.maxSpeed, closeTo(b.maxSpeed, 1e-9), reason: reason);
    expect(a.movingMs, b.movingMs, reason: reason);
    expect(a.pauseMs, b.pauseMs, reason: reason);
    expect(a.queueMs, b.queueMs, reason: reason);
    expect(a.startAlt, closeTo(b.startAlt, 1e-9), reason: reason);
    expect(a.endAlt, closeTo(b.endAlt, 1e-9), reason: reason);
    expect(a.difficulty, b.difficulty, reason: reason);
  }
  for (int i = 0; i < full.points.length; i += 97) {
    expect(inc.altitude[i], closeTo(full.altitude[i], 1e-9), reason: reason);
    expect(inc.speed[i], closeTo(full.speed[i], 1e-9), reason: reason);
  }
}

/// Three synthetic days back to back: 12 lifts, 12 runs, ~8 hours.
List<TrackPoint> longDay(int seed) {
  final out = <TrackPoint>[];
  int offset = 0;
  for (int k = 0; k < 3; k++) {
    final pts = SyntheticDayGenerator.fullDay(seed: seed + k).points;
    for (final p in pts) {
      out.add(
        TrackPoint(
          t: p.t + offset,
          lat: p.lat,
          lon: p.lon,
          alt: p.alt,
          speed: p.speed,
          accuracy: p.accuracy,
          heading: p.heading,
        ),
      );
    }
    offset = out.last.t - pts.first.t + 60000;
  }
  return out;
}
