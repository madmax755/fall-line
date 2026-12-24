import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/database.dart';
import '../../services/tracking_service.dart';
import '../day/time_split.dart';
import '../theme.dart';
import '../widgets.dart';
import 'today_chart.dart';

/// Today's totals: the three numbers people ask each other about first, then
/// the day on a clock (every run, where the time went), then the rest.
class TodayPanel extends StatelessWidget {
  final DayAnalysis day;
  final bool recording;
  final VoidCallback onOpen;
  const TodayPanel({super.key, required this.day, required this.recording, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final s = day.stats;
    final hm = DateFormat('HH:mm');
    String at(int ms) => hm.format(DateTime.fromMillisecondsSinceEpoch(ms));
    if (s.isEmpty) {
      return SurfaceCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SectionHeader('TODAY', padding: EdgeInsets.only(bottom: Space.sm + 2)),
            EmptyState(
              compact: true,
              icon: recording ? Icons.satellite_alt : Icons.downhill_skiing,
              title: recording ? 'Nothing yet' : 'Nothing recorded yet today',
              message: recording
                  ? 'Runs, vertical and top speed build up here through the day.'
                  : 'Runs, vertical and top speed build up here once you start.',
            ),
          ],
        ),
      );
    }

    void open() {
      Haptics.tick();
      onOpen();
    }

    // Only the header needs to announce the day link. The stats and chart
    // remain readable on their own, with the same shortcut for touch users.
    Widget dayLink(List<Widget> children, {bool primary = false}) => Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: open,
            excludeFromSemantics: true,
            canRequestFocus: primary,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: children,
              ),
            ),
          ),
        );

    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          dayLink([
            Semantics(
              container: true,
              button: true,
              label: 'Open today’s details, ${at(s.firstTime)} to ${at(s.lastTime)}',
              excludeSemantics: true,
              onTap: open,
              child: Row(
                children: [
                  Expanded(
                    child: SectionHeader('TODAY',
                        padding: EdgeInsets.zero, trailing: '${at(s.firstTime)}–${at(s.lastTime)}'),
                  ),
                  const SizedBox(width: Space.xs),
                  const Icon(Icons.chevron_right, size: 20, color: AppColors.textDim),
                ],
              ),
            ),
            const SizedBox(height: Space.sm + 2),
            StatStrip(
              framed: false,
              flex: const [5, 7, 7],
              stats: [
                InlineStat.number(
                  label: 'Runs',
                  number: s.runCount.toDouble(),
                  format: (v) => v.round().toString(),
                  color: AppColors.skiing,
                  size: StatSize.hero,
                ),
                InlineStat.number(
                    label: 'Vertical', number: s.verticalDescentM, format: formatMetres, unit: 'm', size: StatSize.hero),
                InlineStat.number(label: 'Top speed', number: s.topSpeed, format: formatSpeed, unit: speedUnit, size: StatSize.hero),
              ],
            ),
            if (s.runCount > 0) ...[
              const SizedBox(height: Space.md),
              const Hairline(),
              const SizedBox(height: Space.md),
              TodayChart(sessions: day.sessions),
            ],
          ], primary: true),
          // No day tap target behind the legend, its expanded panel or divider.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (s.runCount == 0) ...[const Hairline(), const SizedBox(height: Space.md)],
                TimeSplit(stats: s),
                const SizedBox(height: Space.sm),
                const Hairline(),
              ],
            ),
          ),
          dayLink([
            StatStrip(
              framed: false,
              stats: [
                InlineStat.number(
                    label: 'Distance', number: s.skiDistanceM, format: formatDistance, unit: distanceUnit, size: StatSize.compact),
                InlineStat.number(
                    label: 'Lifts',
                    number: s.liftCount.toDouble(),
                    format: (v) => v.round().toString(),
                    color: AppColors.lift,
                    size: StatSize.compact),
                InlineStat.number(label: 'Highest', number: s.maxAltitudeM, format: formatMetres, unit: 'm', size: StatSize.compact),
              ],
            ),
          ]),
        ],
      ),
    );
  }
}

/// Before the first recording of the day: how the last day out went.
class LastDayPanel extends StatelessWidget {
  final DayRow day;
  final VoidCallback onOpen;
  const LastDayPanel({super.key, required this.day, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final s = day.stats!;
    final date = dayFromKey(day.day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SectionHeader('LAST DAY', trailing: DateFormat('EEE d MMM').format(date).toUpperCase()),
        SurfaceCard(
          onTap: onOpen,
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          semanticLabel: 'Last day, ${DateFormat('EEEE d MMMM').format(date)}: ${s.runCount} runs, '
              '${formatMetres(s.verticalDescentM)} metres vertical, top speed ${formatSpeed(s.topSpeed)} $speedUnitSpoken. '
              'Opens the day',
          child: Row(
            children: [
              Expanded(
                child: StatStrip(
                  framed: false,
                  flex: const [5, 7, 7],
                  stats: [
                    InlineStat(label: 'Runs', value: '${s.runCount}', color: AppColors.skiing),
                    InlineStat(label: 'Vertical', value: formatMetres(s.verticalDescentM), unit: 'm'),
                    InlineStat(label: 'Top speed', value: formatSpeed(s.topSpeed), unit: speedUnit),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 20, color: AppColors.textDim),
            ],
          ),
        ),
      ],
    );
  }
}
