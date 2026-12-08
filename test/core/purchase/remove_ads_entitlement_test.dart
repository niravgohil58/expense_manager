import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'package:expense_app/core/purchase/purchase_constants.dart';
import 'package:expense_app/core/purchase/remove_ads_entitlement.dart';

PurchaseDetails _purchase(String productId, PurchaseStatus status) =>
    PurchaseDetails(
      productID: productId,
      verificationData: PurchaseVerificationData(
        localVerificationData: '',
        serverVerificationData: '',
        source: 'test',
      ),
      transactionDate: null,
      status: status,
    );

void main() {
  const removeAds = PurchaseConstants.removeAdsProductId;

  test('a failed store query keeps the local flag', () {
    expect(
      evaluateRemoveAdsEntitlement(queryFailed: true, ownedPurchases: const []),
      RemoveAdsEntitlement.keep,
    );
  });

  test('owning Remove Ads grants it', () {
    expect(
      evaluateRemoveAdsEntitlement(
        queryFailed: false,
        ownedPurchases: [_purchase(removeAds, PurchaseStatus.purchased)],
      ),
      RemoveAdsEntitlement.grant,
    );
  });

  test('a successful query without Remove Ads revokes it (refund)', () {
    expect(
      evaluateRemoveAdsEntitlement(
        queryFailed: false,
        ownedPurchases: [_purchase('other_product', PurchaseStatus.purchased)],
      ),
      RemoveAdsEntitlement.revoke,
    );
  });

  test('a pending purchase is not ownership yet', () {
    expect(
      evaluateRemoveAdsEntitlement(
        queryFailed: false,
        ownedPurchases: [_purchase(removeAds, PurchaseStatus.pending)],
      ),
      RemoveAdsEntitlement.revoke,
    );
  });
}
