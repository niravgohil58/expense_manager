import 'package:in_app_purchase/in_app_purchase.dart';

import 'purchase_constants.dart';

/// What the launch-time ownership check should do with the local
/// "ads removed" flag.
enum RemoveAdsEntitlement {
  /// The store confirms the user owns Remove Ads.
  grant,

  /// The store answered and the user does not own it (refunded or revoked).
  revoke,

  /// The store could not be asked; leave the local flag as it is.
  keep,
}

/// Decides the entitlement from a store ownership query.
///
/// [queryFailed] must be true whenever the store did not answer successfully
/// (offline, billing unavailable). A failed query never revokes, so a paying
/// user does not see ads just because they are offline. A pending purchase
/// is not ownership yet.
RemoveAdsEntitlement evaluateRemoveAdsEntitlement({
  required bool queryFailed,
  required Iterable<PurchaseDetails> ownedPurchases,
}) {
  if (queryFailed) return RemoveAdsEntitlement.keep;
  final owned = ownedPurchases.any(
    (p) =>
        p.productID == PurchaseConstants.removeAdsProductId &&
        (p.status == PurchaseStatus.purchased ||
            p.status == PurchaseStatus.restored),
  );
  return owned ? RemoveAdsEntitlement.grant : RemoveAdsEntitlement.revoke;
}
