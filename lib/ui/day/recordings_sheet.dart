import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/day_import.dart';
import '../../core/format.dart';
import '../../core/motion_classifier.dart';
import '../../data/database.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets.dart';
import 'recording_time.dart';
import 'trim_sheet.dart';

/// A confirmed edit runs after the sheet closes, so dismissing a sheet
/// during a write can't lose the refresh or the backup notification.
typedef _Edit = Future<bool> Function(AppDatabase db);

/// The recordings that make up [day].
/// A deleted one stays listed with Undo while the sheet is open, and can be
/// restored from Recently deleted after that. True when anything changed.
///
/// [recordingNow] locks the controls while the recorder is running.
Future<bool> showRecordingsSheet(
  BuildContext context, {
  required int day,
  required Map<int, List<TrackAnalysis>> recordings,
  bool recordingNow = false,
  VoidCallback? onSaving,
}) async {
  bool changed = false;
  final app = AppScope.of(context);
  final edit = await showAppSheet<_Edit>(
    context,
    title: 'Recordings',
    subtitle: recordingNow
        ? 'Stop recording to edit this day.'
        : 'Trims and merges are permanent. Deleted recordings stay in Recently deleted for '
              '${AppDatabase.keepDeleted.inDays} days.',
    builder: (_) =>
        _Recordings(day: day, recordings: recordings, locked: recordingNow, onChanged: () => changed = true),
  );
  if (edit != null) {
    onSaving?.call();
    try {
      if (await edit(app.db)) {
        changed = true;
        unawaited(app.account.daysChanged());
        app.historyChanged.value++;
        if (context.mounted) showSnack(context, 'Recording saved');
      } else if (context.mounted) {
        showSnack(context, 'The recording changed or is still running. Reopen Recordings to try again.');
      }
    } catch (_) {
      if (context.mounted) showSnack(context, 'Could not save the recording. Please try again.');
    }
  }
  return changed;
}

class _Recordings extends StatefulWidget {
  final int day;
  final Map<int, List<TrackAnalysis>> recordings;
  final bool locked;
  final VoidCallback onChanged;
  const _Recordings({required this.day, required this.recordings, required this.locked, required this.onChanged});

  @override
  State<_Recordings> createState() => _RecordingsState();
}

class _RecordingsState extends State<_Recordings> with AppState<_Recordings> {
  List<StoredSpan>? _spans;

  /// Deleted while this sheet is open, by recording: what it was and the
  /// deletion that Undo restores.
  final Map<int, ({StoredSpan span, int deletion})> _deleted = {};
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (_) {
      _error = 'Could not edit the recording. Please try again.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final spans = await app.db.recordingSpans(widget.day);
    if (!mounted) return;
    setState(() => _spans = spans);
  }

  String _what(StoredSpan span) {
    final parts = widget.recordings[span.sessionId] ?? const <TrackAnalysis>[];
    final stats = DayStats.combine(parts.map((a) => a.stats));
    final runs = stats.runCount, lifts = stats.liftCount;
    return [
      if (!stats.isEmpty) '${formatDuration(stats.totalMs)} recorded',
      if (runs > 0) '$runs ${runs == 1 ? 'run' : 'runs'}',
      if (lifts > 0) '$lifts ${lifts == 1 ? 'lift' : 'lifts'}',
      if (stats.skiDistanceM >= 100) '${formatDistance(stats.skiDistanceM)}\u00a0$distanceUnit',
      if (runs == 0 && lifts == 0) 'no runs or lifts',
    ].join(' · ');
  }

  Future<void> _merge(StoredSpan a, StoredSpan b) async {
    final day = widget.day;
    final ok = await confirm(
      context,
      title: 'Merge recordings?',
      message:
          'Replace ${recordingTime(a.firstTime)} – ${recordingTime(a.lastTime)} and '
          '${recordingTime(b.firstTime)} – ${recordingTime(b.lastTime)} with one recording? '
          'All GPS points stay. The ${formatDuration(b.firstTime - a.lastTime)} gap stays off the track. '
          'This cannot be undone.',
      action: 'Merge',
      destructive: true,
    );
    if (ok && mounted) Navigator.pop<_Edit>(context, (db) => db.mergeRecordings(day, a, b));
  }

  Future<void> _trim(StoredSpan span) async {
    final day = widget.day;
    final points = await app.db.pointsForSession(span.sessionId);
    if (!mounted) return;
    if (points.length != span.pointCount || points.first.t != span.firstTime || points.last.t != span.lastTime) {
      _error = 'The recording changed. Reopen Recordings to try again.';
      return;
    }
    final cut = await showTrimSheet(context, points);
    if (cut != null && mounted) {
      Navigator.pop<_Edit>(context, (db) => db.trimRecording(day, span, from: cut.from, to: cut.to));
    }
  }

  Future<void> _delete(StoredSpan span) async {
    final spans = _spans ?? const [];
    final last = spans.length == 1;
    final range = '${recordingTime(span.firstTime)} to ${recordingTime(span.lastTime)}';
    final ok = await confirm(
      context,
      title: 'Delete this recording?',
      message:
          'The recording from $range and its ${span.pointCount} GPS points will be removed. '
          '${last ? 'It is the only one of this day, so the day goes with it. ' : ''}'
          'You can undo this, or restore it from Recently deleted in History for ${AppDatabase.keepDeleted.inDays} days.',
      action: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final deletion = await app.db.deleteSession(span.sessionId);
    if (deletion == null) {
      _error = 'That recording is still running. Stop it first.';
      return;
    }
    _deleted[span.sessionId] = (span: span, deletion: deletion);
    unawaited(app.account.daysChanged());
    app.historyChanged.value++;
    widget.onChanged();
    await _load();
  }

  Future<void> _undo(int sessionId) async {
    final d = _deleted[sessionId];
    if (d == null) return;
    await app.db.restoreDeleted(d.deletion);
    _deleted.remove(sessionId);
    unawaited(app.account.daysChanged());
    app.historyChanged.value++;
    widget.onChanged();
    await _load();
  }

  Widget _deletedRow(StoredSpan span) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.sm),
    child: Row(
      children: [
        const Icon(Icons.timeline, size: Sizes.icon, color: AppColors.textFaint),
        const SizedBox(width: Space.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${recordingTime(span.firstTime)} – ${recordingTime(span.lastTime)}',
                style: AppType.heading.copyWith(
                  fontSize: 17,
                  fontFeatures: AppType.tabular,
                  color: AppColors.textFaint,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              const SizedBox(height: 2),
              const Text('Deleted', style: AppType.caption),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: () => _run(() => _undo(span.sessionId)),
          icon: const Icon(Icons.undo),
          label: const Text('Undo'),
        ),
      ],
    ),
  );

  Widget _liveRow(StoredSpan span) {
    final compact = MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1) < 360;
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!widget.locked && span.canTrim)
          TextButton.icon(
            onPressed: () => _run(() => _trim(span)),
            icon: const Icon(Icons.content_cut, size: Sizes.iconSm),
            label: const Text('Trim'),
          ),
        IconButton(
          tooltip: span.active || widget.locked
              ? 'Stop recording before deleting it'
              : 'Delete the recording from ${recordingTime(span.firstTime)}',
          icon: const Icon(Icons.delete_outline),
          color: AppColors.stop,
          onPressed: span.active || widget.locked ? null : () => _run(() => _delete(span)),
        ),
      ],
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${recordingTime(span.firstTime)} – ${span.active ? 'now' : recordingTime(span.lastTime)}',
          style: AppType.heading.copyWith(fontSize: 17, fontFeatures: AppType.tabular),
        ),
        const SizedBox(height: 2),
        Text(span.active ? 'Recording now · ${_what(span)}' : _what(span), style: AppType.caption),
        if (span.otherDays) const Text('Spans multiple days', style: AppType.caption),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                details,
                Align(alignment: Alignment.centerRight, child: actions),
              ],
            )
          : Row(
              children: [
                Icon(
                  span.active ? Icons.fiber_manual_record : Icons.timeline,
                  size: Sizes.icon,
                  color: span.active ? AppColors.stop : AppColors.textDim,
                ),
                const SizedBox(width: Space.md),
                Expanded(child: details),
                actions,
              ],
            ),
    );
  }

  Widget _between(StoredSpan a, StoredSpan b) {
    if (widget.locked || _deleted.containsKey(a.sessionId) || _deleted.containsKey(b.sessionId) || !a.canMergeWith(b)) {
      return const Hairline();
    }
    return Row(
      children: [
        const Expanded(child: Hairline()),
        Flexible(
          flex: 8,
          child: TextButton.icon(
            onPressed: () => _run(() => _merge(a, b)),
            icon: const Icon(Icons.merge, size: Sizes.iconSm),
            label: const Text('Merge recordings', textAlign: TextAlign.center),
          ),
        ),
        const Expanded(child: Hairline()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final live = _spans;
    // What is stored, and what was deleted here, in the order they were recorded.
    final spans = live == null
        ? null
        : ([...live, for (final d in _deleted.values) d.span]..sort((a, b) {
            final order = a.firstTime.compareTo(b.firstTime);
            return order != 0 ? order : a.sessionId.compareTo(b.sessionId);
          }));
    return AbsorbPointer(
      absorbing: _busy,
      child: spans == null
          ? const Padding(
              padding: EdgeInsets.all(Space.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_error case final message?) InlineBanner(tone: BannerTone.error, title: message),
                for (final (i, span) in spans.indexed) ...[
                  if (i > 0) _between(spans[i - 1], span),
                  _deleted.containsKey(span.sessionId) ? _deletedRow(span) : _liveRow(span),
                ],
              ],
            ),
    );
  }
}
