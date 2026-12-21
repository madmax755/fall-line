/// The optional tip jar: three consumable products, the same ids on the App
/// Store and Google Play. A tip unlocks nothing. Prices always come from the
/// store, never from this file.
library;

/// Product ids, in the order the sheet shows them.
const tipSmallId = 'tip_small';
const tipMediumId = 'tip_medium';
const tipLargeId = 'tip_large';

/// Every tip product the app asks the store for.
const tipProductIds = {tipSmallId, tipMediumId, tipLargeId};

/// One tip tier: the store id and the name the sheet uses.
class TipTier {
  final String id;

  /// Friendly name on the card. Not a store title.
  final String label;

  /// One short line under the name.
  final String detail;

  const TipTier({required this.id, required this.label, required this.detail});
}

/// Small, medium, large — ski-hut names, nothing unlocked.
const tipTiers = [
  TipTier(id: tipSmallId, label: 'Hot Chocolate', detail: 'A small tip'),
  TipTier(id: tipMediumId, label: 'Après Pint', detail: 'A medium tip'),
  TipTier(id: tipLargeId, label: 'Lift Pass', detail: 'A big tip'),
];

/// The tier for [id], or null if it is not a tip product.
TipTier? tipTierOf(String id) {
  for (final tier in tipTiers) {
    if (tier.id == id) return tier;
  }
  return null;
}
