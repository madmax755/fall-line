/// A single GPS fix. Pure Dart, no Flutter imports anywhere under lib/core.
class TrackPoint {
  /// Epoch milliseconds (UTC).
  final int t;
  final double lat;
  final double lon;

  /// Altitude in metres (as close to mean sea level as the platform gives us).
  final double alt;

  /// Ground speed in m/s from the receiver (Doppler). Negative when unknown.
  final double speed;

  /// Estimated horizontal accuracy in metres. Negative when unknown.
  final double accuracy;

  /// Course over ground in degrees. Negative when unknown.
  final double heading;

  /// Barometric pressure in hPa at the time of the fix. Negative when unknown
  /// (no barometer, or recorded before pressure was captured).
  final double pressure;

  /// First fix after a deliberate recording break. No motion, smoothing
  /// or altitude correction can be inferred across that boundary.
  final bool breakBefore;

  const TrackPoint({
    required this.t,
    required this.lat,
    required this.lon,
    required this.alt,
    this.speed = -1,
    this.accuracy = -1,
    this.heading = -1,
    this.pressure = -1,
    this.breakBefore = false,
  });

  TrackPoint withBreak(bool value) => value == breakBefore ? this : TrackPoint(
        t: t, lat: lat, lon: lon, alt: alt, speed: speed, accuracy: accuracy, heading: heading,
        pressure: pressure, breakBefore: value,
      );

  DateTime get time => DateTime.fromMillisecondsSinceEpoch(t, isUtc: true);

  @override
  String toString() => 'TrackPoint($t, $lat, $lon, alt=$alt, v=$speed)';
}

/// Continuous stretches to classify independently, even if the gap was
/// short. The usual single stretch can reuse the original list.
Iterable<List<TrackPoint>> continuousTracks(List<TrackPoint> points) sync* {
  int start = 0;
  for (int i = 1; i < points.length; i++) {
    if (points[i].breakBefore) {
      yield points.sublist(start, i);
      start = i;
    }
  }
  if (points.isNotEmpty) yield start == 0 ? points : points.sublist(start);
}
