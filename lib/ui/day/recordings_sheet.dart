import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/day_import.dart';
import '../../core/format.dart';
import '../../core/motion_classifier.dart';
import '../../data/database.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets.dart';
import 'trim_sheet.dart';

/// A confirmed edit runs after the sheet closes, so dismissing a sheet
/// during a write can't lose the refresh or the backup notification.
typedef _Edit = Future<bool> Function(AppDatabase db);

/// The recordings that make up [day].
/// A deleted one stays listed with Undo while the sheet is open, and can be
/// restored from Recently deleted after that. True when anything changed.
///
/// [recordingNow]: today is being recorded, and nothing of it can be deleted
/// until that is stopped.
Future<bool> showRecordingsSheet(BuildContext context,
    {required int day, required List<TrackAnalysis> sessions, bool recordingNow = false}) async {
  bool changed = false;
  final app = AppScope.of(context);
  final edit = await showAppSheet<_Edit>(
    context,
    title: 'Recordings',
    subtitle: recordingNow
        ? 'Stop recording to edit this day.'
        : 'Trims and merges are permanent. Deleted recordings stay in Recently deleted for '
            '${AppDatabase.keepDeleted.inDays} days.',
    builder: (_) => _Recordings(day: day, sessions: sessions, locked: recordingNow, onChanged: () => changed = true),
  );
  if (edit != null) {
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

String _clock(int ms) => DateFormat('HH:mm').format(DateTime.fromMillisecondsSinceEpoch(ms));

class _Recordings extends StatefulWidget {
  final int day;
  final List<TrackAnalysis> sessions;
  final bool locked;
  final VoidCallback onChanged;
  const _Recordings({required this.day, required this.sessions, required this.locked, required this.onChanged});

  @override
  State<_Recordings> createState() => _RecordingsState();
}

class _RecordingsState extends State<_Recordings> with AppState<_Recordings> {
  List<StoredSpan>? _spans;

  /// Deleted while this sheet is open, by recording: what it was and the
  /// deletion that Undo restores.
  final Map<int, ({StoredSpan span, int deletion})> _deleted = {};
  bool _busy = false;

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
    // A merged recording has one analysis on each side of every break.
    final stats = DayStats.combine([
      for (final a in widget.sessions)
        if (a.points.isNotEmpty && a.points.first.t >= span.firstTime && a.points.first.t <= span.lastTime) a.stats,
    ]);
    final runs = stats.runCount, lifts = stats.liftCount;
    return [
      formatDuration(span.lastTime - span.firstTime),
      if (runs > 0) '$runs ${runs == 1 ? 'run' : 'runs'}',
      if (lifts > 0) '$lifts ${lifts == 1 ? 'lift' : 'lifts'}',
      if (stats.skiDistanceM >= 100) '${formatDistance(stats.skiDistanceM)}\u00a0$distanceUnit',
      if (runs == 0 && lifts == 0) 'no runs or lifts',
    ].join(' · ');
  }

  Future<void> _merge(StoredSpan a, StoredSpan b) async {
    if (_busy) return;
    final day = widget.day;
    final ok = await confirm(
      context,
      title: 'Merge recordings?',
      message: 'Replace ${_clock(a.firstTime)} – ${_clock(a.lastTime)} and '
          '${_clock(b.firstTime)} – ${_clock(b.lastTime)} with one recording? '
          'All GPS points stay. The ${formatDuration(b.firstTime - a.lastTime)} gap stays off the track. '
          'This cannot be undone.',
      action: 'Merge',
      destructive: true,
    );
    if (ok && mounted && !_busy) Navigator.pop<_Edit>(context, (db) => db.mergeRecordings(day, a, b));
  }

  Future<void> _trim(StoredSpan span) async {
    if (_busy) return;
    _busy = true;
    final day = widget.day;
    try {
      final points = await app.db.pointsForSession(span.sessionId);
      if (!mounted) return;
      if (points.length != span.pointCount || points.first.t != span.firstTime || points.last.t != span.lastTime) {
        showSnack(context, 'The recording changed. Reopen Recordings to try again.');
        return;
      }
      final cut = await showTrimSheet(context, points);
      if (cut != null && mounted) {
        Navigator.pop<_Edit>(context, (db) => db.trimRecording(day, span, from: cut.from, to: cut.to));
      }
    } catch (_) {
      if (mounted) showSnack(context, 'Could not open the recording. Please try again.');
    } finally {
      _busy = false;
    }
  }

  Future<void> _delete(StoredSpan span) async {
    final spans = _spans ?? const [];
    final last = spans.length == 1;
    final range = '${_clock(span.firstTime)} to ${_clock(span.lastTime)}';
    final ok = await confirm(
      context,
      title: 'Delete this recording?',
      message: 'The recording from $range and its ${span.pointCount} GPS points will be removed. '
          '${last ? 'It is the only one of this day, so the day goes with it. ' : ''}'
          'You can undo this, or restore it from Recently deleted in History for ${AppDatabase.keepDeleted.inDays} days.',
      action: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted || _busy) return;
    _busy = true;
    try {
      final deletion = await app.db.deleteSession(span.sessionId);
      if (!mounted) return;
      if (deletion == null) {
        showSnack(context, 'That recording is still running. Stop it first.');
        return;
      }
      _deleted[span.sessionId] = (span: span, deletion: deletion);
      unawaited(app.account.daysChanged());
      widget.onChanged();
      await _load();
    } finally {
      _busy = false;
    }
  }

  Future<void> _undo(int sessionId) async {
    final d = _deleted[sessionId];
    if (d == null || _busy) return;
    _busy = true;
    try {
      await app.db.restoreDeleted(d.deletion);
      if (!mounted) return;
      _deleted.remove(sessionId);
      unawaited(app.account.daysChanged());
      widget.onChanged();
      await _load();
    } finally {
      _busy = false;
    }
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
                    '${_clock(span.firstTime)} – ${_clock(span.lastTime)}',
                    style: AppType.heading.copyWith(
                        fontSize: 17,
                        fontFeatures: AppType.tabular,
                        color: AppColors.textFaint,
                        decoration: TextDecoration.lineThrough),
                  ),
                  const SizedBox(height: 2),
                  const Text('Deleted', style: AppType.caption),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () => _undo(span.sessionId),
              icon: const Icon(Icons.undo),
              label: const Text('Undo'),
            ),
          ],
        ),
      );

  Widget _liveRow(StoredSpan span) => Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          children: [
            if (span.active || MediaQuery.sizeOf(context).width / ReadoutScale.of(context) >= 360) ...[
              Icon(span.active ? Icons.fiber_manual_record : Icons.timeline,
                  size: Sizes.icon, color: span.active ? AppColors.stop : AppColors.textDim),
              const SizedBox(width: Space.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_clock(span.firstTime)} – ${span.active ? 'now' : _clock(span.lastTime)}',
                    style: AppType.heading.copyWith(fontSize: 17, fontFeatures: AppType.tabular),
                  ),
                  const SizedBox(height: 2),
                  Text(span.active ? 'Recording now · ${_what(span)}' : _what(span), style: AppType.caption),
                  if (span.otherDays) const Text('Spans multiple days', style: AppType.caption),
                ],
              ),
            ),
            if (!widget.locked && span.canTrim)
              TextButton.icon(
                onPressed: () => _trim(span),
                icon: const Icon(Icons.content_cut, size: Sizes.iconSm),
                label: const Text('Trim'),
              ),
            IconButton(
              tooltip: span.active || widget.locked
                  ? 'Stop recording before deleting it'
                  : 'Delete the recording from ${_clock(span.firstTime)}',
              icon: const Icon(Icons.delete_outline),
              color: AppColors.stop,
              onPressed: span.active || widget.locked ? null : () => _delete(span),
            ),
          ],
        ),
      );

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
            onPressed: () => _merge(a, b),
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
        : ([...live, for (final d in _deleted.values) d.span]..sort((a, b) => a.firstTime.compareTo(b.firstTime)));
    return Container(
      child: spans == null
          ? const Padding(padding: EdgeInsets.all(Space.xl), child: Center(child: CircularProgressIndicator()))
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, span) in spans.indexed) ...[
                  if (i > 0) _between(spans[i - 1], span),
                  _deleted.containsKey(span.sessionId) ? _deletedRow(span) : _liveRow(span),
                ],
              ],
            ),
    );
  }
}
