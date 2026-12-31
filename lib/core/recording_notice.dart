/// What the ongoing notification says while recording (pure Dart): on top
/// what is happening now, below it the day so far.
library;

import 'format.dart';
import 'lift_progress.dart';
import 'motion_classifier.dart';

typedef RecordingNotice = ({
  String title,
  String text,
  ({Activity activity, bool atStation, bool paused, bool miles}) state,
});

/// Serialize writes to the ongoing notification. The recorder ticks every
/// five seconds, so allow a second of jitter on the usual two-tick interval.
class RecordingNoticeUpdates {
  final Future<bool> Function(RecordingNotice) send;
  RecordingNoticeUpdates(this.send);

  RecordingNotice? _shown, _attempted;
  Duration _next = Duration.zero;
  Future<void> _pending = Future.value();
  bool _closed = false;
  int _revision = 0;

  Future<void> show(RecordingNotice notice, Duration elapsed) {
    final revision = ++_revision;
    _pending = _pending.then((_) async {
      // A slow platform call may span several ticks. Only send the newest.
      if (_closed || revision != _revision) return;
      if (_shown?.title == notice.title && _shown?.text == notice.text) return;
      if (elapsed < _next && notice.state == _attempted?.state) return;
      // Back off even on failure, but retry the same content when due.
      _next = elapsed + const Duration(seconds: 9);
      _attempted = notice;
      try {
        if (await send(notice)) _shown = notice;
      } catch (_) {
        // A channel error must not break the queue or prevent Stop.
      }
    });
    return _pending;
  }

  /// Discard queued writes and let any platform call in progress finish.
  Future<void> close() {
    _closed = true;
    return _pending;
  }
}

/// "~4 min" until [at]; "<1 min" when nearly there.
String _in(int at, int nowMs) {
  final s = (at - nowMs) / 1000;
  if (s <= 50) return '<1 min';
  final min = (s / 60).round();
  return min < 60 ? '~$min min' : '~${min ~/ 60} h ${(min % 60).toString().padLeft(2, '0')}';
}

/// The day in a line: "6 runs · ↓ 4,210 m · top 58.6 mph".
String _day(DayStats day) {
  final r = day.runCount == 1 ? '1 run' : '${day.runCount} runs';
  final top = day.runCount > 0 && day.topSpeed > 0 ? ' · top ${formatSpeed(day.topSpeed)} $speedUnit' : '';
  return '$r · ↓ ${formatMetres(day.verticalDescentM)} m$top';
}

/// The notification's title and text.
///
/// * On a mapped lift: its name and when the top is reached (and the next
///   mid-station before it), or that it has stopped.
/// * Skiing: run number and current speed in the chosen units.
/// * Standing after a run: that run's drop, time and top speed.
///
/// [lift] is the progress up the lift being ridden as last worked out (its
/// arrival times are clock times, so it stays good between analyses);
/// [lastRun] the newest finished run of this recording; [runNumber] which
/// run of the day is being skied.
RecordingNotice recordingNotice({
  required DayStats day,
  required Activity activity,
  required int nowMs,
  LiftProgress? lift,
  Segment? lastRun,
  int? runNumber,
  double? speedMps,
  String appName = 'Fall Line',
}) {
  final text = _day(day);
  String? title;
  var atStation = false;
  switch (activity) {
    case Activity.lift:
      if (lift == null) {
        title = 'On a lift';
      } else {
        final name = lift.name ?? 'Lift';
        final end = lift.descends ? 'bottom' : 'top';
        final way = lift.descends ? 'on the way down' : 'on the way up';
        final top = lift.arriveAt, mid = lift.midStationAt;
        if (lift.paused || top == null) {
          title = '$name · ${lift.paused ? 'stopped' : way}';
        } else if (top <= nowMs + 15000) {
          atStation = true;
          title = '$name · at the $end';
        } else if (mid != null && mid > nowMs + 15000) {
          title = '$name · mid ${_in(mid, nowMs)} · $end ${_in(top, nowMs)}';
        } else {
          title = '$name · $end in ${_in(top, nowMs)}';
        }
      }
    case Activity.skiing:
      title = runNumber == null ? 'Skiing' : 'Skiing · run $runNumber';
      if (speedMps != null && speedMps.isFinite && speedMps > 0) {
        title += ' · ${toSpeedUnit(speedMps).round()} $speedUnit';
      }
    case Activity.idle:
      if (lastRun != null) {
        final name = lastRun.name == null || lastRun.name!.isEmpty ? 'Last run' : lastRun.name!;
        title = '$name · ${formatMetres(lastRun.verticalDropM)} m · ${formatRunTime(lastRun.movingMs)}'
            ' · ${formatSpeed(lastRun.maxSpeed)} $speedUnit';
      }
  }
  return (
    title: title ?? appName,
    text: title == null ? 'Recording · $text' : text,
    state: (activity: activity, atStation: atStation, paused: lift?.paused ?? false, miles: useMiles),
  );
}
