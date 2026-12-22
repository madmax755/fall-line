import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:skitracker/core/geo.dart';
import 'package:skitracker/core/lift_lines.dart';
import 'package:skitracker/core/motion_classifier.dart';
import 'package:skitracker/core/piste_chain.dart';
import 'package:skitracker/core/pistes.dart';
import 'package:skitracker/core/ski_route.dart';
import 'package:skitracker/core/slope_status.dart';
import 'package:skitracker/core/tile_math.dart';
import 'package:skitracker/core/track_point.dart';
import 'package:skitracker/services/piste_service.dart';
import 'package:skitracker/ui/map/piste_scene.dart';

// Synthetic one-second fixes on real lines. Only the end heights are
// measured, so this checks classification, not the actual slope profile.
List<TrackPoint> _traverse(MapWay way, int start, int end, double speed, {int startMs = 0}) {
  final length = polylineLengthM(way.coords);
  return [
    for (final p in samplesAlong(way.coords, (length / speed).round() + 1))
      TrackPoint(
        t: startMs + (p.atM / speed * 1000).round(),
        lat: p.lat,
        lon: p.lon,
        alt: start + (end - start) * p.atM / length,
        speed: speed,
        accuracy: 5,
      ),
  ];
}

// Model modest GPS errors and gaps. Use the same ten patterns on each trip.
List<TrackPoint> _noisy(List<TrackPoint> points, int seed) {
  final rng = math.Random(seed);
  final fixes = <TrackPoint>[];
  for (final p in points) {
    if (rng.nextDouble() < 0.08) continue;
    final pos = destination(p.lat, p.lon, rng.nextDouble() * 360, rng.nextDouble() * 5);
    fixes.add(TrackPoint(
      t: p.t,
      lat: pos.lat,
      lon: pos.lon,
      alt: p.alt + rng.nextDouble() * 5 - 2.5,
      speed: p.speed,
      accuracy: 5,
    ));
  }
  return fixes;
}

void main() {
  final data = jsonDecode(File('test/fixtures/resort_lines.json').readAsStringSync()) as Map;
  // As on a phone that has cached several trips.
  final index = PisteIndex([for (final tile in data.values) ...decodeWays(jsonEncode(tile))]);
  final scene = PisteScene.of(index);
  final graph = SkiGraph.of(index);
  final lines = LiftLines(index.ways);

  for (final entry in data.entries) {
    test('${entry.key} — map, lift, descent and directions', () {
      final tile = entry.value;
      final heights = (tile['heights'] as List).cast<int>();
      final [lift, piste] = decodeWays(jsonEncode(tile));
      final up = _traverse(lift, heights[0], heights[1], 4);
      final down = _traverse(piste, heights[2], heights[3], 10, startMs: up.last.t + 30000);
      final station = up.first;
      expect(PisteService.tileAt(station.lat, station.lon).toString(), tile['tile']);
      final x = mercatorX(up.last.lon), y = mercatorY(up.last.lat);
      final visible = scene.query(x - 0.00001, y - 0.00001, x + 0.00001, y + 0.00001);
      expect(visible.map((w) => w.way.id), unorderedEquals([lift.id, piste.id]));

      const classifier = MotionClassifier();
      // Stop at the bottom so a descent directly under a gondola is
      // evaluated as a finished pass rather than a possible ride in progress.
      final end = down.last;
      final points = [
        ...up,
        ...down,
        for (int i = 1; i <= 60; i++)
          TrackPoint(t: end.t + i * 1000, lat: end.lat, lon: end.lon, alt: end.alt, speed: 0, accuracy: 5),
      ];
      // Starting before the map has downloaded still gives a usable day.
      final unmapped = classifier.analyze(points);
      expect(unmapped.stats.liftCount, 1);
      expect(unmapped.stats.runCount, 1);

      final day = classifier.analyze(points, lines: lines);
      index.label(day);
      expect(day.lifts.single.name, lift.name);
      expect(day.runs.single.name, piste.name);
      // Smoothing rounds off the two ends, particularly on steep runs.
      final drop = heights[2] - heights[3];
      expect(day.stats.verticalDescentM, closeTo(drop, drop * 0.10));
      expect(slopeNameKey(piste.name), isNotEmpty, reason: 'ratings and piste chains need a usable name');

      for (int seed = 0; seed < 10; seed++) {
        final noisy = classifier.analyze(_noisy(points, seed), lines: lines);
        index.label(noisy);
        expect(noisy.lifts.map((s) => s.name), [lift.name], reason: 'GPS seed $seed');
        expect(noisy.runs.map((s) => s.name), [piste.name], reason: 'GPS seed $seed');
      }

      final route = graph.route(fromLat: station.lat, fromLon: station.lon, toLat: down.last.lat, toLon: down.last.lon);
      expect(route, isNotNull);
      expect(route!.legs.where((l) => l.way != null).map((l) => l.way!.id), containsAllInOrder([lift.id, piste.id]));
    });
  }
}
