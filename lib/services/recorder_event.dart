import '../core/track_point.dart';

/// What a recorder reports to the UI.
///
/// On Android the recorder runs in the recording service's isolate, and only
/// plain data crosses to the UI isolate: [toWire] on the way out, [fromWire]
/// on the way in. Nothing else looks inside the map.
sealed class RecorderEvent {
  const RecorderEvent();

  static const _type = 'e';

  Map<String, Object?> toWire();

  /// Null for what is not an event of the recorder.
  static RecorderEvent? fromWire(Object? data) {
    if (data is! Map) return null;
    return switch (data[_type]) {
      FixReceived._tag => FixReceived._fromWire(data),
      RecordingStarted._tag => switch (data['session']) {
          final num session => RecordingStarted(session.toInt()),
          _ => null,
        },
      RecordingStopped._tag => const RecordingStopped(),
      RecorderProblem._tag => switch (data['msg']) {
          final String msg => RecorderProblem(msg),
          _ => null,
        },
      ShareStatus._tag => ShareStatus._fromWire(data),
      _ => null,
    };
  }
}

/// A fix arrived.
final class FixReceived extends RecorderEvent {
  static const _tag = 'fix';

  final TrackPoint point;

  /// Whether it was good enough to keep.
  final bool stored;

  /// The number of points stored in the recording so far, so the receiver can
  /// tell when it has missed some and must read the database.
  final int count;

  const FixReceived(this.point, {required this.stored, required this.count});

  static FixReceived? _fromWire(Map<Object?, Object?> e) {
    final t = e['t'];
    final lat = e['lat'];
    final lon = e['lon'];
    final alt = e['alt'];
    final spd = e['spd'];
    final acc = e['acc'];
    final hdg = e['hdg'];
    final n = e['n'];
    final prs = e['prs'];
    if (t is! num ||
        lat is! num ||
        lon is! num ||
        alt is! num ||
        spd is! num ||
        acc is! num ||
        hdg is! num ||
        n is! num) {
      return null;
    }
    return FixReceived(
      TrackPoint(
        t: t.toInt(),
        lat: lat.toDouble(),
        lon: lon.toDouble(),
        alt: alt.toDouble(),
        speed: spd.toDouble(),
        accuracy: acc.toDouble(),
        heading: hdg.toDouble(),
        pressure: prs is num ? prs.toDouble() : -1,
      ),
      stored: e['stored'] == true,
      count: n.toInt(),
    );
  }

  @override
  Map<String, Object?> toWire() => {
        RecorderEvent._type: _tag,
        'n': count,
        't': point.t,
        'lat': point.lat,
        'lon': point.lon,
        'alt': point.alt,
        'spd': point.speed,
        'acc': point.accuracy,
        'hdg': point.heading,
        'prs': point.pressure,
        'stored': stored,
      };
}

/// A recording is running, new or continued.
final class RecordingStarted extends RecorderEvent {
  static const _tag = 'started';

  final int sessionId;

  const RecordingStarted(this.sessionId);

  @override
  Map<String, Object?> toWire() => {RecorderEvent._type: _tag, 'session': sessionId};
}

/// The recording has ended.
final class RecordingStopped extends RecorderEvent {
  static const _tag = 'stopped';

  const RecordingStopped();

  @override
  Map<String, Object?> toWire() => {RecorderEvent._type: _tag};
}

/// Trouble with GPS, storage or starting, in words for the user. The next
/// fix clears it.
final class RecorderProblem extends RecorderEvent {
  static const _tag = 'problem';

  final String message;

  const RecorderProblem(this.message);

  @override
  Map<String, Object?> toWire() => {RecorderEvent._type: _tag, 'msg': message};
}

/// How sharing the position with the friend group is going.
final class ShareStatus extends RecorderEvent {
  static const _tag = 'share';

  /// Positions not yet sent.
  final int pending;

  /// The group no longer has this member.
  final bool memberGone;
  final DateTime? sharedAt;

  const ShareStatus({required this.pending, required this.memberGone, required this.sharedAt});

  static ShareStatus _fromWire(Map<Object?, Object?> e) {
    final at = e['sharedAt'];
    final pending = e['pending'];
    return ShareStatus(
      pending: pending is num ? pending.toInt() : 0,
      memberGone: e['memberGone'] == true,
      sharedAt: at is num ? DateTime.fromMillisecondsSinceEpoch(at.toInt()) : null,
    );
  }

  @override
  Map<String, Object?> toWire() => {
        RecorderEvent._type: _tag,
        'pending': pending,
        'memberGone': memberGone,
        'sharedAt': sharedAt?.millisecondsSinceEpoch,
      };
}

/// What the UI asks of the recording service.
enum RecorderCommand {
  /// End the recording for good.
  stop('stop'),
  reloadSettings('reload');

  final String wire;

  const RecorderCommand(this.wire);

  static RecorderCommand? fromWire(Object? data) {
    for (final c in values) {
      if (c.wire == data) return c;
    }
    return null;
  }
}
