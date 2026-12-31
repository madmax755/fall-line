import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals, mapEquals;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/day_profile.dart';
import '../../core/format.dart';
import '../../core/motion_classifier.dart';
import '../theme.dart';

/// The day so far on a clock: one bar per run, where it was skied and as tall
/// as its vertical, over a ribbon of where the time went (skiing, lifts,
/// standing). Answers "how is the day going, and how did that run compare"
/// at a glance. The newest run is the bright one.
class TodayChart extends StatelessWidget {
  /// Today's recordings, including imports that may arrive out of order.
  final List<TrackAnalysis> sessions;

  const TodayChart({super.key, required this.sessions});

  @override
  Widget build(BuildContext context) {
    final spans = <TimeSpan>[];
    final times = <Segment, int>{};
    int? start, end;
    for (final session in sessions) {
      if (session.points.isEmpty) continue;
      start = math.min(start ?? session.points.first.t, session.points.first.t);
      end = math.max(end ?? session.points.last.t, session.points.last.t);
      // An overlapping import must not move another recording's bars.
      final moving = movingSpans(session);
      spans.addAll(moving);
      for (final run in session.runs) {
        times[run] = runBarTime(run, moving);
      }
    }
    final runs = times.keys.toList()..sort((a, b) => times[a]!.compareTo(times[b]!));
    final avg = runs.isEmpty ? 0.0 : runs.fold<double>(0, (a, r) => a + r.verticalDropM) / runs.length;
    final best = runs.isEmpty ? null : runs.reduce((a, b) => b.verticalDropM > a.verticalDropM ? b : a);
    final scale = ReadoutScale.of(context);
    final spoken = StringBuffer('Vertical per run: ');
    spoken.write([
      for (int i = 0; i < runs.length; i++) 'run ${i + 1} ${formatMetres(runs[i].verticalDropM)} metres',
    ].join(', '));
    if (runs.length > 1) spoken.write('. Average ${formatMetres(avg)} metres');
    return Semantics(
      container: true,
      label: spoken.toString(),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ReadoutScale(
            child: Row(
              children: [
                Expanded(
                  child: Text('VERTICAL PER RUN',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.label.copyWith(fontSize: 12)),
                ),
                if (runs.length > 1) ...[
                  const SizedBox(width: Space.sm),
                  CustomPaint(size: const Size(14, 2), painter: _DashPainter(AppColors.textDim)),
                  const SizedBox(width: 6),
                  Text('avg ${formatMetres(avg)} m', maxLines: 1, style: AppType.mono.copyWith(fontSize: 12)),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.sm),
          SizedBox(
            height: _TodayPainter.heightFor(scale),
            child: CustomPaint(
              painter: _TodayPainter(
                runs: runs,
                spans: spans,
                times: times,
                start: start ?? 0,
                end: end ?? 0,
                avg: runs.length > 1 ? avg : null,
                best: runs.length > 1 ? best : null,
                scale: scale,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One stretch of the ribbon: on a lift, or skiing.
typedef TimeSpan = ({int start, int end, bool lift});

/// When the skier was on a lift or moving on a run. A run counts from one
/// lift to the next, lunch included; only its moving parts are skiing here.
List<TimeSpan> movingSpans(TrackAnalysis a) {
  final out = <TimeSpan>[];
  for (final g in a.segments) {
    if (g.type == SegmentType.lift) {
      out.add((start: g.startTime, end: g.endTime, lift: true));
    } else if (g.type == SegmentType.run) {
      // A pause shorter than half a minute is still skiing.
      int? from, to;
      final last = math.min(g.endIndex, a.points.length - 1);
      for (int i = g.startIndex; i <= last; i++) {
        final moving = i < a.speed.length && a.speed[i] >= a.config.idleSpeed;
        if (!moving) continue;
        if (from != null && a.points[i].t - a.points[to!].t > 30000) {
          out.add((start: a.points[from].t, end: a.points[to].t, lift: false));
          from = null;
        }
        from ??= i;
        to = i;
      }
      if (from != null) out.add((start: a.points[from].t, end: a.points[to!].t, lift: false));
    }
  }
  return out;
}

/// Centre the bar on the downhill ribbon. When a break splits a run,
/// use its longest moving stretch so the bar never sits over lunch.
int runBarTime(Segment run, List<TimeSpan> spans) {
  TimeSpan? longest;
  for (final span in spans) {
    if (span.lift || span.start < run.startTime || span.end > run.endTime) continue;
    if (longest == null || span.end - span.start > longest.end - longest.start) longest = span;
  }
  return longest == null ? (run.startTime + run.endTime) ~/ 2 : (longest.start + longest.end) ~/ 2;
}

/// Positions along the clock, in time order. Separate coincident laps by a
/// pixel where space allows, leaving room for the remaining bars at the edge.
List<({double centre, double width})> runBars(List<double> positions, double width, double maxBarWidth) {
  const minimum = 2.0;
  final gap = math.min(minimum + 1, (width - minimum) / math.max(1, positions.length - 1));
  final centres = <double>[];
  for (final x in positions) {
    final left = centres.isEmpty ? minimum / 2 : centres.last + gap;
    final right = width - minimum / 2 - (positions.length - centres.length - 1) * gap;
    centres.add(math.min(right, math.max(left, x)));
  }
  return List.generate(centres.length, (i) {
    final cx = centres[i];
    var bar = math.min(maxBarWidth, 2.0 * math.min(cx, width - cx));
    if (i > 0) bar = math.min(bar, (cx - centres[i - 1]) * 0.8);
    if (i + 1 < centres.length) bar = math.min(bar, (centres[i + 1] - cx) * 0.8);
    return (centre: cx, width: math.max(minimum, bar));
  });
}

class _DashPainter extends CustomPainter {
  final Color color;
  _DashPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = size.height;
    final y = size.height / 2;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 3, size.width), y), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

class _TodayPainter extends CustomPainter {
  final List<Segment> runs;
  final List<TimeSpan> spans;
  final Map<Segment, int> times;
  final int start, end;
  final double? avg;
  final Segment? best;
  final double scale;

  _TodayPainter({
    required this.runs,
    required this.spans,
    required this.times,
    required this.start,
    required this.end,
    required this.avg,
    required this.best,
    required this.scale,
  });

  static const double _bars = 64;
  static const double _ribbon = 6;
  static double _label(double scale) => 16 * scale;
  static double _ticks(double scale) => 16 * scale;
  static double heightFor(double scale) => _label(scale) + _bars + 6 + _ribbon + 4 + _ticks(scale);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    if (w < 4 || end < start) return;
    // Reserve half a bar at either edge of the timeline.
    final barW = (w / math.max(1, runs.length) * 0.5).clamp(4.0, 16.0);
    double x(int t) => end == start ? w / 2 : barW / 2 + (t - start) / (end - start) * (w - barW);
    final top = _label(scale);
    final floor = top + _bars;

    // Ground line.
    canvas.drawLine(Offset(0, floor + 0.5), Offset(w, floor + 0.5), Paint()..color = AppColors.hairline);

    final maxV = runs.fold<double>(1, (m, r) => math.max(m, r.verticalDropM));
    double h(double v) => math.max(3.0, v / maxV * _bars);

    // Average: dashed, under the bars so they stay crisp.
    final avg = this.avg;
    if (avg != null) {
      final y = floor - h(avg);
      final p = Paint()
        ..color = AppColors.textDim.withValues(alpha: 0.8)
        ..strokeWidth = 1;
      for (double d = 0; d < w; d += 7) {
        canvas.drawLine(Offset(d, y), Offset(math.min(d + 4, w), y), p);
      }
    }

    final latest = runs.isEmpty ? null : runs.last;
    final bars = runBars([for (final run in runs) x(times[run]!)], w, barW);
    for (var i = 0; i < runs.length; i++) {
      final r = runs[i];
      final cx = bars[i].centre;
      final width = bars[i].width;
      final bh = h(r.verticalDropM);
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(cx - width / 2, floor - bh, width, bh),
        topLeft: const Radius.circular(3),
        topRight: const Radius.circular(3),
      );
      final now = identical(r, latest);
      canvas.drawRRect(rect, Paint()..color = now ? AppColors.skiing : AppColors.skiing.withValues(alpha: 0.55));
    }

    // The newest run's vertical over its bar; the best one's too when that
    // is another run.
    final scaler = TextScaler.linear(scale);
    Rect? labelBounds;
    void label(Segment r, Color color) {
      final tp = TextPainter(
        text: TextSpan(
            text: formatMetres(r.verticalDropM),
            style: AppType.mono.copyWith(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
        textDirection: ui.TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final cx = bars[runs.indexOf(r)].centre;
      final left = (cx - tp.width / 2).clamp(0.0, math.max(0.0, w - tp.width)).toDouble();
      final at = Offset(left, floor - h(r.verticalDropM) - tp.height - 2);
      final bounds = Rect.fromLTWH(at.dx - 3, at.dy - 1, tp.width + 6, tp.height + 2);
      // Compare the actual cutouts after clamping near the edges. Latest wins.
      if (tp.width <= w && !(labelBounds?.overlaps(bounds) ?? false)) {
        labelBounds = bounds;
        canvas.drawRRect(RRect.fromRectAndRadius(bounds, const Radius.circular(Radii.sm / 2)),
            Paint()..color = AppColors.surface);
        tp.paint(canvas, at);
      }
      tp.dispose();
    }

    final best = this.best;
    if (latest != null) label(latest, AppColors.text);
    if (best != null && !identical(best, latest)) label(best, AppColors.textDim);

    // Ribbon: where the time went. Standing is the ribbon itself.
    final ribbonTop = floor + 6;
    final ribbon = RRect.fromRectAndRadius(
        Rect.fromLTWH(barW / 2, ribbonTop, w - barW, _ribbon), const Radius.circular(_ribbon / 2));
    canvas.drawRRect(ribbon, Paint()..color = AppColors.surfaceHigh);
    canvas.save();
    canvas.clipRRect(ribbon);
    for (final s in spans) {
      final l = x(s.start), r = math.max(x(s.end), l + 1.5);
      canvas.drawRect(Rect.fromLTRB(l, ribbonTop, r, ribbonTop + _ribbon),
          Paint()..color = s.lift ? AppColors.lift : AppColors.skiing);
    }
    canvas.restore();

    // Clock times along the bottom, never cut at the edges.
    final ticks = timeTicks(start, end, math.max(2, (w / (64 * scale)).floor()));
    final hm = DateFormat('HH:mm');
    final style = AppType.mono.copyWith(fontSize: 11, color: AppColors.textFaint);
    double lastRight = -double.infinity;
    for (final t in ticks) {
      final tp = TextPainter(
        text: TextSpan(text: hm.format(DateTime.fromMillisecondsSinceEpoch(t)), style: style),
        textDirection: ui.TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final left = (x(t) - tp.width / 2).clamp(0.0, math.max(0.0, w - tp.width)).toDouble();
      if (left >= lastRight + 8) {
        tp.paint(canvas, Offset(left, ribbonTop + _ribbon + 4));
        lastRight = left + tp.width;
      }
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(_TodayPainter old) =>
      !listEquals(old.runs, runs) ||
      !mapEquals(old.times, times) ||
      !listEquals(old.spans, spans) ||
      old.start != start ||
      old.end != end ||
      old.avg != avg ||
      old.best != best ||
      old.scale != scale;
}
