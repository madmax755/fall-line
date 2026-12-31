import 'dart:async';

import 'package:in_app_review/in_app_review.dart';

import '../core/review_prompt_policy.dart';
import '../data/settings.dart';

/// The app's numeric id on the App Store (its "Apple ID" in App Store
/// Connect). Public: it is in the app's App Store address. iOS needs it to
/// open the listing; Android finds the app by its package name.
const appStoreId = '6847429282';

/// The store's own review features, behind an interface so tests can fake
/// them (the real one talks to a plugin).
abstract interface class StoreReview {
  /// Whether this phone can show the store's review prompt at all.
  Future<bool> isAvailable();

  /// Ask the store to show its prompt. The store may decide not to.
  Future<void> requestReview();

  /// Open the app's page in the store, to rate it there.
  Future<void> openStoreListing();
}

/// [StoreReview] through the `in_app_review` plugin.
class InAppStoreReview implements StoreReview {
  const InAppStoreReview();

  @override
  Future<bool> isAvailable() => InAppReview.instance.isAvailable();

  @override
  Future<void> requestReview() => InAppReview.instance.requestReview();

  @override
  Future<void> openStoreListing() => InAppReview.instance.openStoreListing(appStoreId: appStoreId);
}

/// A [StoreReview] that does nothing: for an app assembled without plugins.
class NoStoreReview implements StoreReview {
  const NoStoreReview();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<void> requestReview() async {}

  @override
  Future<void> openStoreListing() async {}
}

/// Asks for a review at the right moments ([ReviewPromptPolicy]) and
/// remembers that it did, in [settings].
class ReviewPrompter {
  final AppSettings settings;
  final StoreReview store;
  final DateTime Function() _now;
  bool _asking = false;

  ReviewPrompter(this.settings, {this.store = const InAppStoreReview(), DateTime Function()? now})
      : _now = now ?? DateTime.now;

  /// A recording has just stopped and its day, with [runs] runs, is shown.
  /// Asks the store's prompt to show itself when the policy allows. Never
  /// throws; true when the store was asked.
  Future<bool> recordingFinished({required int runs}) async {
    if (_asking) return false;
    _asking = true;
    try {
      final now = _now();
      if (!ReviewPromptPolicy.shouldAsk(settings.review, runs: runs, now: now)) return false;
      if (!await store.isAvailable()) return false;
      // Written down before asking: a store that fails half-way must not
      // lead to being asked again at the next stop.
      await settings.noteReviewAsked(now);
      await store.requestReview();
      return true;
    } catch (_) {
      // A review prompt is never worth an error.
      return false;
    } finally {
      _asking = false;
    }
  }

  /// [recordingFinished] without waiting for it, for the stop flow.
  void recordingFinishedLater({required int runs}) => unawaited(recordingFinished(runs: runs));

  /// The app's page in the store. False when it could not be opened.
  Future<bool> openStoreListing() async {
    try {
      await store.openStoreListing();
      return true;
    } catch (_) {
      return false;
    }
  }
}
