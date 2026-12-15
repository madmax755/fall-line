import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skitracker/core/review_prompt_policy.dart';
import 'package:skitracker/data/settings.dart';
import 'package:skitracker/services/review_prompt.dart';

import 'support/fake_store_review.dart';

void main() {
  final day1 = DateTime(2026, 12, 5, 9);
  final day2 = DateTime(2026, 12, 6, 16);

  group('the policy', () {
    bool ask(ReviewPromptState s, {int runs = 8, DateTime? now}) =>
        ReviewPromptPolicy.shouldAsk(s, runs: runs, now: now ?? day2);

    test('a good day after the first day: ask', () {
      expect(ask(ReviewPromptState(firstUse: day1)), isTrue);
      expect(ask(ReviewPromptState(firstUse: day1), runs: ReviewPromptPolicy.minRuns), isTrue);
    });

    test('never on the first day of use, nor when it is not known', () {
      expect(ask(ReviewPromptState(firstUse: day1), now: DateTime(2026, 12, 5, 23, 59)), isFalse);
      expect(ask(const ReviewPromptState()), isFalse);
      // Just after midnight is the next day.
      expect(ask(ReviewPromptState(firstUse: DateTime(2026, 12, 5, 23, 50)), now: DateTime(2026, 12, 6, 0, 5)), isTrue);
    });

    test('not after a day with fewer runs than the minimum', () {
      expect(ReviewPromptPolicy.minRuns, 5);
      expect(ask(ReviewPromptState(firstUse: day1), runs: 4), isFalse);
      expect(ask(ReviewPromptState(firstUse: day1), runs: 0), isFalse);
    });

    test('at most once in 60 days', () {
      final asked = DateTime(2026, 12, 6, 16);
      final s = ReviewPromptState(firstUse: day1, lastAsked: asked, asks: 1);
      expect(ask(s, now: asked.add(const Duration(days: 1))), isFalse);
      expect(ask(s, now: asked.add(const Duration(days: 59, hours: 23))), isFalse);
      expect(ask(s, now: asked.add(const Duration(days: 60))), isTrue);
      // A clock put back: the last ask seems to be in the future.
      expect(ask(s, now: asked.subtract(const Duration(days: 3))), isFalse);
    });

    test('at most three times in all', () {
      final long = DateTime(2020);
      expect(ask(ReviewPromptState(firstUse: long, lastAsked: long, asks: 2)), isTrue);
      expect(ask(ReviewPromptState(firstUse: long, lastAsked: long, asks: 3)), isFalse);
      expect(ask(ReviewPromptState(firstUse: long, lastAsked: long, asks: 7)), isFalse);
    });
  });

  group('the prompter', () {
    Future<AppSettings> load(Map<String, Object> prefs) async {
      SharedPreferences.setMockInitialValues(prefs);
      final s = AppSettings();
      await s.load();
      return s;
    }

    test('the first use is written once, under its own key, and is no sign of an earlier install', () async {
      final s = await load({});
      expect(s.review.firstUse, isNull);
      expect(s.hadStoredValues, isFalse);
      await s.noteFirstUse(day1);
      await s.noteFirstUse(day2);
      expect(s.review.firstUse, day1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {'review.firstUse'});
      final again = AppSettings();
      await again.load();
      expect(again.review.firstUse, day1);
      expect(again.hadStoredValues, isFalse, reason: 'the introduction is still shown on a new install');
    });

    test('asks the store directly after a good day, and remembers it across restarts', () async {
      final s = await load({'displayName': 'Max', 'review.firstUse': day1.millisecondsSinceEpoch});
      final store = FakeStoreReview();
      var now = day2;
      final prompter = ReviewPrompter(s, store: store, now: () => now);

      expect(await prompter.recordingFinished(runs: 3), isFalse);
      expect(store.availabilityChecks, 0, reason: 'nothing is asked of the store on a short day');

      expect(await prompter.recordingFinished(runs: 9), isTrue);
      expect((store.availabilityChecks, store.requests), (1, 1));
      // The next good day is too soon.
      now = day2.add(const Duration(days: 1));
      expect(await prompter.recordingFinished(runs: 12), isFalse);
      expect(store.requests, 1);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('review.asks'), 1);
      expect(prefs.getInt('review.lastAsked'), day2.millisecondsSinceEpoch);
      expect(prefs.getString('displayName'), 'Max', reason: 'nothing else is touched');
      final again = AppSettings();
      await again.load();
      expect((again.review.asks, again.review.lastAsked, again.review.firstUse), (1, day2, day1));
    });

    test('three asks at most, each 60 days apart', () async {
      final s = await load({'review.firstUse': day1.millisecondsSinceEpoch});
      final store = FakeStoreReview();
      var now = day2;
      final prompter = ReviewPrompter(s, store: store, now: () => now);
      for (int i = 0; i < 6; i++) {
        await prompter.recordingFinished(runs: 10);
        now = now.add(const Duration(days: 61));
      }
      expect(store.requests, 3);
      expect(s.review.asks, 3);
    });

    test('no prompt on a phone without one, and that does not count as an ask', () async {
      final s = await load({'review.firstUse': day1.millisecondsSinceEpoch});
      final store = FakeStoreReview(available: false);
      final prompter = ReviewPrompter(s, store: store, now: () => day2);
      expect(await prompter.recordingFinished(runs: 10), isFalse);
      expect(store.requests, 0);
      expect(s.review.asks, 0);
    });

    test('a failing store is swallowed', () async {
      final s = await load({'review.firstUse': day1.millisecondsSinceEpoch});
      final store = FakeStoreReview(fail: true);
      final prompter = ReviewPrompter(s, store: store, now: () => day2);
      expect(await prompter.recordingFinished(runs: 10), isFalse);
      expect(await prompter.openStoreListing(), isFalse);
      store
        ..fail = false
        ..available = true;
      expect(await prompter.openStoreListing(), isTrue);
      expect(store.listings, 2);
    });

    test('the App Store id is a plain number', () {
      expect(appStoreId, matches(RegExp(r'^\d{9,10}$')));
    });
  });
}
