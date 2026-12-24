import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/motion_classifier.dart';
import '../../core/track_point.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets.dart';
import 'recording_time.dart';

typedef TrimRange = ({int from, int to});

Future<TrimRange?> showTrimSheet(BuildContext context, List<TrackPoint> points) => showAppSheet<TrimRange>(
  context,
  title: 'Trim recording',
  subtitle: 'Drag either end to keep the part in blue. The line shows altitude over time.',
  builder: (_) => _Trim(points),
);

class _Trim extends StatefulWidget {
  final List<TrackPoint> points;
  const _Trim(this.points);

  @override
  State<_Trim> createState() => _TrimState();
}

class _TrimState extends State<_Trim> with AppState<_Trim> {
  Timer? _timer;
  DayStats? _preview;
  bool _failed = false;
  List<TrackPoint> get points => widget.points;
  int get duration => points.last.t - points.first.t;
  late RangeValues _range = RangeValues(0, duration.toDouble());
  int _start = 0;
  late int _end = points.length - 1;
  int get removed => _start + points.length - 1 - _end;
  String _time(int t) => recordingTime(t, seconds: true);

  @override
  void initState() {
    super.initState();
    _analyse();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Use elapsed time, even across a break or sparse GPS coverage. Include
  // every fix at each endpoint, just like the database's BETWEEN.
  int _lowerBound(int t) {
    int lo = 0, hi = points.length;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      if (points[mid].t < t) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  void _change(RangeValues values) {
    final start = _lowerBound(points.first.t + values.start.round());
    final end = _lowerBound(points.first.t + values.end.round() + 1) - 1;
    setState(() => _range = values);
    if (start == _start && end == _end) return;
    _start = start;
    _end = end;
    _preview = null;
    _failed = false;
    _timer?.cancel();
    if (_valid) _timer = Timer(const Duration(milliseconds: 180), _analyse);
  }

  bool get _valid => _start < _end && points[_start].t < points[_end].t;

  Future<void> _analyse() async {
    final start = _start, end = _end;
    try {
      final parts = await app.tracking.analyseRecording(points.sublist(start, end + 1));
      if (!mounted || start != _start || end != _end) return;
      setState(() => _preview = DayStats.combine(parts.map((p) => p.stats)));
    } catch (_) {
      if (mounted && start == _start && end == _end) setState(() => _failed = true);
    }
  }

  Future<void> _save() async {
    final cut = (from: points[_start].t, to: points[_end].t);
    final ok = await confirm(
      context,
      title: 'Trim recording?',
      message:
          'Keep ${_time(cut.from)} – ${_time(cut.to)} and permanently remove '
          '${groupThousands(removed)} GPS ${removed == 1 ? 'point' : 'points'} outside this range? '
          'This cannot be undone.',
      action: 'Trim',
      destructive: true,
    );
    if (ok && mounted) Navigator.pop(context, cut);
  }

  String get _summary {
    if (!_valid) return 'Keep at least two GPS fixes at different times.';
    if (_failed) return 'Could not calculate this range. Try again.';
    final stats = _preview;
    if (stats == null) return 'Updating…';
    if (stats.isEmpty) return 'No usable GPS fixes in this range. Keep a longer section.';
    return '${formatDuration(stats.totalMs)} recorded  ·  '
        '${stats.runCount} ${stats.runCount == 1 ? 'run' : 'runs'}  ·  '
        '${stats.liftCount} ${stats.liftCount == 1 ? 'lift' : 'lifts'}\n'
        '${formatDistance(stats.skiDistanceM)} $distanceUnit  ·  '
        '${formatMetres(stats.verticalDescentM)} m vertical  ·  ${formatSpeed(stats.topSpeed)} $speedUnit';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          child: SizedBox(
            height: 110,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(child: CustomPaint(painter: _Altitude(points))),
                for (final start in [true, false])
                  FractionallySizedBox(
                    alignment: start ? Alignment.centerLeft : Alignment.centerRight,
                    widthFactor: (start ? _range.start / duration : 1 - _range.end / duration).clamp(0.0, 1.0),
                    child: const ColoredBox(color: AppColors.scrim),
                  ),
              ],
            ),
          ),
        ),
        RangeSlider(
          // The track is inset by one Material thumb radius on each side.
          padding: const EdgeInsets.symmetric(horizontal: Space.lg - 10, vertical: Space.lg),
          max: duration.toDouble(),
          values: _range,
          onChanged: _change,
          semanticFormatterCallback: (offset) => _time(points.first.t + offset.round()),
        ),
        Center(
          child: Text(
            _valid ? '${_time(points[_start].t)} – ${_time(points[_end].t)}' : 'Select a longer range',
            textAlign: TextAlign.center,
            style: AppType.heading.copyWith(fontFeatures: AppType.tabular),
          ),
        ),
        const SizedBox(height: Space.sm),
        // Reserve the readout while reclassifying. A bottom sheet that
        // shrinks mid-drag moves the slider out from under the finger.
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: MediaQuery.textScalerOf(context).scale(58)),
          child: Center(
            child: Semantics(
              liveRegion: true,
              child: Text(
                _summary,
                style: AppType.caption.copyWith(fontFeatures: AppType.tabular),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.lg),
        PrimaryButton(
          label: 'Save trim',
          icon: Icons.content_cut,
          onPressed: removed > 0 && _preview?.isEmpty == false ? _save : null,
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      ],
    );
  }
}

/// Raw fixes keep both ends selectable even when the classifier drops them.
class _Altitude extends CustomPainter {
  final List<TrackPoint> points;
  const _Altitude(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    final low = points.map((p) => p.alt).reduce(math.min);
    final high = points.map((p) => p.alt).reduce(math.max);
    final stroke = Paint()
      ..color = AppColors.accent
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final fill = Paint()..color = AppColors.tintFill(AppColors.accent);
    double x(TrackPoint p) => size.width * (p.t - points.first.t) / (points.last.t - points.first.t);
    double y(TrackPoint p) => high == low ? size.height / 2 : 2 + (size.height - 4) * (high - p.alt) / (high - low);
    for (final part in continuousTracks(points)) {
      final path = Path()..moveTo(x(part.first), y(part.first));
      for (final p in part.skip(1)) {
        path.lineTo(x(p), y(p));
      }
      canvas.drawPath(path, stroke);
      path
        ..lineTo(x(part.last), size.height)
        ..lineTo(x(part.first), size.height)
        ..close();
      canvas.drawPath(path, fill);
    }
  }

  @override
  bool shouldRepaint(_Altitude oldDelegate) => points != oldDelegate.points;
}
