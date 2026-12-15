/// When the app may ask the store's own review prompt to show itself.
///
/// Only after a good moment: a day of real skiing has just been recorded and
/// its summary is on screen. Never on the first day the app is used, never
/// more often than every [cooldown], and never more than [maxAsks] times in
/// all. The store decides whether its prompt actually appears (both stores
/// limit it further); the app never asks whether the skier likes it first,
/// never offers anything for a review, and never shows a prompt of its own.
library;

/// What is remembered between asks (`review.*` in the settings).
class ReviewPromptState {
  /// When the app was first opened on this install (with this feature).
  final DateTime? firstUse;

  /// When the store's prompt was last asked for.
  final DateTime? lastAsked;

  /// How many times it was asked for, ever.
  final int asks;

  const ReviewPromptState({this.firstUse, this.lastAsked, this.asks = 0});
}

class ReviewPromptPolicy {
  /// A day with this many runs was a real day on the snow: a few runs could
  /// be a try-out or a recording started by mistake.
  static const minRuns = 5;

  /// At most one ask in this long.
  static const cooldown = Duration(days: 60);

  /// Never more asks than this.
  static const maxAsks = 3;

  const ReviewPromptPolicy._();

  /// Whether to ask, at [now], after a recording that ended with [runs] runs
  /// in its day.
  static bool shouldAsk(ReviewPromptState state, {required int runs, required DateTime now}) {
    if (runs < minRuns) return false;
    if (state.asks >= maxAsks) return false;
    // Not known when the app was first used: count today as the first day.
    final first = state.firstUse;
    if (first == null || !_laterDay(now, than: first)) return false;
    final last = state.lastAsked;
    // A clock put back makes the last ask seem to be in the future: wait.
    if (last != null && now.difference(last) < cooldown) return false;
    return true;
  }

  /// Whether [a] falls on a later calendar day (local time) than [than].
  static bool _laterDay(DateTime a, {required DateTime than}) {
    final x = a.toLocal(), y = than.toLocal();
    return DateTime(x.year, x.month, x.day).isAfter(DateTime(y.year, y.month, y.day));
  }
}
