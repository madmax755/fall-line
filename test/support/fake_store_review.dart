import 'package:skitracker/services/review_prompt.dart';

/// A store that records what it was asked, and fails when told to.
class FakeStoreReview implements StoreReview {
  bool available;

  /// Throw from every call.
  bool fail;
  int availabilityChecks = 0, requests = 0, listings = 0;

  FakeStoreReview({this.available = true, this.fail = false});

  void _maybeFail() {
    if (fail) throw StateError('store failed');
  }

  @override
  Future<bool> isAvailable() async {
    availabilityChecks++;
    _maybeFail();
    return available;
  }

  @override
  Future<void> requestReview() async {
    requests++;
    _maybeFail();
  }

  @override
  Future<void> openStoreListing() async {
    listings++;
    _maybeFail();
  }
}
