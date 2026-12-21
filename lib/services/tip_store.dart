import 'package:in_app_purchase/in_app_purchase.dart';

import '../core/tip_tiers.dart';

/// A tip product as the store priced it. [price] is [ProductDetails.price]:
/// the localised string, never a hardcoded amount.
class TipOffer {
  final String id;
  final String price;
  const TipOffer({required this.id, required this.price});
}

/// What came back from asking the store for the tip products.
class TipCatalog {
  final List<TipOffer> offers;
  final List<String> notFound;
  final String? error;
  const TipCatalog({
    this.offers = const [],
    this.notFound = const [],
    this.error,
  });
}

/// Where a purchase is, as the sheet needs it.
enum TipPurchaseStatus { pending, purchased, restored, canceled, error }

/// One update from the store about a tip purchase.
class TipPurchaseEvent {
  final String productId;
  final TipPurchaseStatus status;
  final bool pendingComplete;
  final bool userCanceled;
  final String? errorMessage;

  /// The store's own purchase object, handed back to [TipStore.completePurchase].
  final Object token;

  const TipPurchaseEvent({
    required this.productId,
    required this.status,
    required this.pendingComplete,
    required this.token,
    this.userCanceled = false,
    this.errorMessage,
  });
}

/// The store, behind an interface so tests can fake availability, products,
/// purchases, cancellation and errors.
abstract interface class TipStore {
  /// Whether this phone can talk to the App Store or Google Play.
  Future<bool> isAvailable();

  /// Ask the store for [ids]. Prices in the result are the store's own.
  Future<TipCatalog> queryProducts(Set<String> ids);

  /// Purchases as they happen, including ones unfinished from last time.
  Stream<List<TipPurchaseEvent>> get purchaseUpdates;

  /// Start a consumable purchase of [productId]. False if the store refused
  /// to start it. The result arrives later on [purchaseUpdates].
  Future<bool> buyConsumable(String productId);

  /// Tell the store the purchase has been delivered.
  Future<void> completePurchase(TipPurchaseEvent purchase);
}

/// [TipStore] through the official `in_app_purchase` plugin.
class PluginTipStore implements TipStore {
  final InAppPurchase _iap;
  final Map<String, ProductDetails> _details = {};

  PluginTipStore({InAppPurchase? iap}) : _iap = iap ?? InAppPurchase.instance;

  @override
  Future<bool> isAvailable() => _iap.isAvailable();

  @override
  Future<TipCatalog> queryProducts(Set<String> ids) async {
    final response = await _iap.queryProductDetails(ids);
    _details
      ..clear()
      ..addEntries(response.productDetails.map((p) => MapEntry(p.id, p)));
    return TipCatalog(
      offers: [
        for (final p in response.productDetails)
          TipOffer(id: p.id, price: p.price),
      ],
      notFound: response.notFoundIDs,
      error: response.error?.message,
    );
  }

  @override
  Stream<List<TipPurchaseEvent>> get purchaseUpdates => _iap.purchaseStream.map(
    (purchases) => [for (final p in purchases) _eventOf(p)],
  );

  @override
  Future<bool> buyConsumable(String productId) async {
    final details = _details[productId];
    if (details == null) return false;
    return _iap.buyConsumable(
      purchaseParam: PurchaseParam(productDetails: details),
    );
  }

  @override
  Future<void> completePurchase(TipPurchaseEvent purchase) {
    final token = purchase.token;
    if (token is! PurchaseDetails) return Future.value();
    return _iap.completePurchase(token);
  }

  static TipPurchaseEvent _eventOf(PurchaseDetails p) {
    final error = p.error;
    final canceled =
        p.status == PurchaseStatus.canceled || _looksCanceled(error);
    return TipPurchaseEvent(
      productId: p.productID,
      status: switch (p.status) {
        PurchaseStatus.pending => TipPurchaseStatus.pending,
        PurchaseStatus.purchased => TipPurchaseStatus.purchased,
        PurchaseStatus.restored => TipPurchaseStatus.restored,
        PurchaseStatus.canceled => TipPurchaseStatus.canceled,
        PurchaseStatus.error =>
          canceled ? TipPurchaseStatus.canceled : TipPurchaseStatus.error,
      },
      pendingComplete: p.pendingCompletePurchase,
      userCanceled: canceled,
      errorMessage: error?.message,
      token: p,
    );
  }

  static bool _looksCanceled(IAPError? error) {
    if (error == null) return false;
    final code = error.code.toLowerCase();
    final message = error.message.toLowerCase();
    return code.contains('cancel') || message.contains('cancel');
  }
}

/// A store that is never there: widget tests, and any build without a plugin.
class NoTipStore implements TipStore {
  const NoTipStore();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<TipCatalog> queryProducts(Set<String> ids) async =>
      TipCatalog(notFound: ids.toList());

  @override
  Stream<List<TipPurchaseEvent>> get purchaseUpdates => const Stream.empty();

  @override
  Future<bool> buyConsumable(String productId) async => false;

  @override
  Future<void> completePurchase(TipPurchaseEvent purchase) async {}
}

/// The tip ids the store should be asked for.
Set<String> get tipStoreIds => tipProductIds;
