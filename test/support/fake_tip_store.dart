import 'dart:async';

import 'package:skitracker/core/tip_tiers.dart';
import 'package:skitracker/services/tip_store.dart';

/// A store whose availability, products and purchase results the test sets.
class FakeTipStore implements TipStore {
  bool available;
  bool hang;
  bool buyStarts;
  TipCatalog catalog;
  Duration delay;

  final List<String> buys = [];
  final List<TipPurchaseEvent> completed = [];
  int availabilityChecks = 0;
  int queries = 0;

  final _updates = StreamController<List<TipPurchaseEvent>>.broadcast();

  FakeTipStore({
    this.available = true,
    this.hang = false,
    this.buyStarts = true,
    this.delay = Duration.zero,
    TipCatalog? catalog,
  }) : catalog = catalog ?? pricedTips();

  /// Localised prices as a store might return them. Tests assert these
  /// strings, so a hardcoded amount in the app would fail.
  static TipCatalog pricedTips({
    String small = '£2.29',
    String medium = '£4.99',
    String large = '£9.99',
  }) => TipCatalog(
    offers: [
      TipOffer(id: tipSmallId, price: small),
      TipOffer(id: tipMediumId, price: medium),
      TipOffer(id: tipLargeId, price: large),
    ],
  );

  void emit(TipPurchaseEvent event) => _updates.add([event]);

  TipPurchaseEvent event({
    required String productId,
    required TipPurchaseStatus status,
    bool pendingComplete = false,
    bool userCanceled = false,
    String? errorMessage,
  }) => TipPurchaseEvent(
    productId: productId,
    status: status,
    pendingComplete: pendingComplete,
    userCanceled: userCanceled,
    errorMessage: errorMessage,
    token: Object(),
  );

  Future<void> _wait() async {
    if (hang) await Completer<void>().future;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }

  @override
  Future<bool> isAvailable() async {
    availabilityChecks++;
    await _wait();
    return available;
  }

  @override
  Future<TipCatalog> queryProducts(Set<String> ids) async {
    queries++;
    await _wait();
    return catalog;
  }

  @override
  Stream<List<TipPurchaseEvent>> get purchaseUpdates => _updates.stream;

  @override
  Future<bool> buyConsumable(String productId) async {
    buys.add(productId);
    return buyStarts;
  }

  @override
  Future<void> completePurchase(TipPurchaseEvent purchase) async {
    completed.add(purchase);
  }

  Future<void> close() => _updates.close();
}
