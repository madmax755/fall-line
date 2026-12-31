import 'package:material_ui/material_ui.dart';

import '../../core/day_profile.dart';
import '../../core/format.dart';
import '../../core/heart_rate.dart';
import '../../services/health_service.dart';
import '../theme.dart';

export '../theme.dart' show DifficultyDot;

/// The few things the Day and History screens need on top of the design
/// system: chart text in sizes the type scale has no step for, the colour of
/// a span of the day. (The piste difficulty dot is [DifficultyDot], in theme.dart.)

/// Monospace read-out text (times, axis labels) at a chart's own size.
TextStyle monoStyle({double size = 12, FontWeight weight = FontWeight.w600, Color color = AppColors.textDim}) =>
    AppType.mono.copyWith(fontSize: size, fontWeight: weight, color: color);

/// Heavy tabular figures, as the read-outs, at any size.
TextStyle figureStyle({double size = 20, Color color = AppColors.text, FontWeight weight = FontWeight.w800}) =>
    AppType.readoutSm.copyWith(fontSize: size, fontWeight: weight, color: color);

Color spanColor(SpanKind kind) => switch (kind) {
      SpanKind.run => AppColors.skiing,
      SpanKind.lift => AppColors.lift,
      SpanKind.stop => AppColors.idle,
      SpanKind.gap => AppColors.hairline,
    };


/// Heart-rate samples across every calendar day spanned by [startMs]..[endMs].
/// For a single-day range this returns [HealthService.dayOf] directly so
/// callers that cache on identity stay fast.
HeartSeries heartSeriesBetween(HealthService health, int startMs, int endMs) {
  if (!health.enabled || endMs < startMs) return HeartSeries.empty;
  final first = dayKey(DateTime.fromMillisecondsSinceEpoch(startMs));
  final last = dayKey(DateTime.fromMillisecondsSinceEpoch(endMs));
  if (first == last) return health.dayOf(first);
  var date = dayFromKey(first);
  final endDate = dayFromKey(last);
  final samples = <(int, num)>[];
  for (int days = 0; days < 14 && !date.isAfter(endDate); days++) {
    final s = health.dayOf(dayKey(date));
    for (int i = 0; i < s.length; i++) {
      samples.add((s.t[i], s.bpm[i]));
    }
    date = DateTime(date.year, date.month, date.day + 1);
  }
  return samples.isEmpty ? HeartSeries.empty : HeartSeries.of(samples);
}

/// A single line that is as wide as the space it is given and shrinks as a
/// whole when its content needs more: a read-out that never wraps or clips,
/// whatever the font and text size. [child] is a [Row]; it may hold a Spacer.
class FitLine extends StatelessWidget {
  final Widget child;
  const FitLine({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: IntrinsicWidth(child: child),
        ),
      ),
    );
  }
}
