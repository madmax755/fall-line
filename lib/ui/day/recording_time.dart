import 'package:intl/intl.dart';

/// On days with a repeated hour, show which occurrence each fix belongs to.
/// Include the offset even when only one side of the transition was recorded.
String recordingTime(int ms, {bool seconds = false}) {
  final local = DateTime.fromMillisecondsSinceEpoch(ms);
  final time = DateFormat(seconds ? 'HH:mm:ss' : 'HH:mm').format(local);
  final start = DateTime(local.year, local.month, local.day);
  final end = DateTime(local.year, local.month, local.day + 1);
  if (start.timeZoneOffset == end.timeZoneOffset) return time;
  final minutes = local.timeZoneOffset.inMinutes;
  final hour = minutes.abs() ~/ 60;
  final fraction = minutes.abs() % 60;
  final suffix = fraction == 0 ? '' : ':${fraction.toString().padLeft(2, '0')}';
  return '$time UTC${minutes < 0 ? '−' : '+'}$hour$suffix';
}
