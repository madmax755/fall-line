import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/tip_tiers.dart';
import 'tip_store.dart';

/// How long to wait for the store to say whether it is there and what the
/// tips cost. After this the sheet shows the unavailable message rather than
/// spinning.
const tipStoreTimeout = Duration(seconds: 12);

/// What the tip sheet is showing.
enum TipJarPhase {
  /// Nothing asked yet.
  idle,

  /// Asking the store.
  loading,

  /// Products and localised prices are in.
  ready,

  /// Store missing, offline, or products not returned.
  unavailable,

  /// A purchase is in flight.
  purchasing,

  /// A tip went through.
  thankYou,
}

/// Optional tips: load the three products, buy one as a consumable, finish
/// the purchase with the store. Nothing in the app is unlocked.
class TipJar extends ChangeNotifier {
  final TipStore store;
  final Duration timeout;

  StreamSubscription<List<TipPurchaseEvent>>? _subscription;
  bool _started = false;
  bool _disposed = false;

  TipJarPhase _phase = TipJarPhase.idle;
  List<TipOffer> _offers = const [];
  String? _buyingId;
  String? _error;
  String? _unavailableReason;

  TipJar({TipStore? store, this.timeout = tipStoreTimeout}) : store = store ?? PluginTipStore();

  TipJarPhase get phase => _phase;
  List<TipOffer> get offers => _offers;
  String? get buyingId => _buyingId;
  String? get error => _error;
  String? get unavailableReason => _unavailableReason;

  /// Localised price for [id], or null if the store has not given one.
  String? priceOf(String id) {
    for (final offer in _offers) {
      if (offer.id == id) return offer.price;
    }
    return null;
  }

  /// Listen for purchases, including ones unfinished from last time. Safe to
  /// call more than once. Never throws.
  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    _subscription = store.purchaseUpdates.listen(
      (events) => unawaited(_onPurchases(events)),
      onError: (Object e) {
        _error = 'The store could not finish that tip.';
        _buyingId = null;
        if (_phase == TipJarPhase.purchasing) {
          _phase = _offers.isEmpty ? TipJarPhase.unavailable : TipJarPhase.ready;
        }
        _notify();
      },
    );
  }

  /// Ask the store for the three tip products. Never throws, never spins
  /// past [timeout].
  Future<void> load() async {
    await start();
    if (_disposed) return;
    if (_phase == TipJarPhase.purchasing) return;
    _phase = TipJarPhase.loading;
    _error = null;
    _unavailableReason = null;
    _notify();
    try {
      final available = await store.isAvailable().timeout(timeout);
      if (_disposed || _phase != TipJarPhase.loading) return;
      if (!available) {
        _becomeUnavailable('Tips are not available on this phone right now.');
        return;
      }
      final catalog = await store.queryProducts(tipProductIds).timeout(timeout);
      if (_disposed || _phase != TipJarPhase.loading) return;
      final byId = {for (final offer in catalog.offers) offer.id: offer};
      final ordered = [
        for (final tier in tipTiers)
          if (byId[tier.id] != null) byId[tier.id]!,
      ];
      if (ordered.isEmpty) {
        _becomeUnavailable('The store did not return the tip products.');
        return;
      }
      _offers = ordered;
      _phase = TipJarPhase.ready;
      _notify();
    } on TimeoutException {
      if (_disposed || _phase != TipJarPhase.loading) return;
      _becomeUnavailable('The store did not answer.');
    } catch (_) {
      if (_disposed || _phase != TipJarPhase.loading) return;
      _becomeUnavailable('Tips are not available on this phone right now.');
    }
  }

  /// Buy [productId] as a consumable. The result arrives on the purchase
  /// stream. Does nothing if a purchase is already in flight.
  Future<void> buy(String productId) async {
    if (_disposed) return;
    if (_phase != TipJarPhase.ready) return;
    if (tipTierOf(productId) == null) return;
    if (priceOf(productId) == null) return;
    _buyingId = productId;
    _error = null;
    _phase = TipJarPhase.purchasing;
    _notify();
    try {
      final started = await store.buyConsumable(productId);
      if (_disposed) return;
      if (!started) {
        _buyingId = null;
        _phase = TipJarPhase.ready;
        _error = 'The store could not start that tip.';
        _notify();
      }
    } catch (_) {
      if (_disposed) return;
      _buyingId = null;
      _phase = TipJarPhase.ready;
      _error = 'The store could not start that tip.';
      _notify();
    }
  }

  /// Leave the thank-you state so another tip can be offered.
  void dismissThankYou() {
    if (_phase != TipJarPhase.thankYou) return;
    _phase = _offers.isEmpty ? TipJarPhase.unavailable : TipJarPhase.ready;
    _notify();
  }

  Future<void> _onPurchases(List<TipPurchaseEvent> events) async {
    for (final event in events) {
      try {
        await _onPurchase(event);
      } catch (_) {
        // One bad update must not stop the rest, or leave a purchase unfinished
        // without trying the others.
      }
    }
  }

  Future<void> _onPurchase(TipPurchaseEvent event) async {
    final ours = tipTierOf(event.productId) != null;
    if (!ours && _buyingId != event.productId) return;
    switch (event.status) {
      case TipPurchaseStatus.pending:
        if (ours) {
          _buyingId = event.productId;
          _phase = TipJarPhase.purchasing;
          _error = null;
          _notify();
        }
      case TipPurchaseStatus.purchased:
      case TipPurchaseStatus.restored:
        if (ours) {
          if (event.pendingComplete) {
            try {
              await store.completePurchase(event);
            } catch (_) {
              if (_disposed) return;
              _buyingId = null;
              _error = 'The store could not finish that tip. Please try again.';
              _phase = _offers.isEmpty ? TipJarPhase.unavailable : TipJarPhase.ready;
              _notify();
              return;
            }
          }
          if (_disposed) return;
          _buyingId = null;
          _error = null;
          _phase = TipJarPhase.thankYou;
          _notify();
        }
        return;
      case TipPurchaseStatus.canceled:
        _buyingId = null;
        _error = null;
        if (_phase == TipJarPhase.purchasing) {
          _phase = _offers.isEmpty ? TipJarPhase.unavailable : TipJarPhase.ready;
        }
        _notify();
      case TipPurchaseStatus.error:
        _buyingId = null;
        if (event.userCanceled) {
          _error = null;
        } else {
          _error = event.errorMessage?.trim().isNotEmpty == true
              ? event.errorMessage
              : 'The store could not complete that tip.';
        }
        if (_phase == TipJarPhase.purchasing) {
          _phase = _offers.isEmpty ? TipJarPhase.unavailable : TipJarPhase.ready;
        }
        _notify();
    }
    if (ours && event.pendingComplete && event.status != TipPurchaseStatus.pending) {
      await store.completePurchase(event);
    }
  }

  void _becomeUnavailable(String reason) {
    _offers = const [];
    _buyingId = null;
    _unavailableReason = reason;
    _phase = TipJarPhase.unavailable;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    _subscription = null;
    super.dispose();
  }
}
