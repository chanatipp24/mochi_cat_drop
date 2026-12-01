import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'ad_service.dart';

/// Manages the non-consumable "remove_ads" In-App Purchase and Restore Purchases flow.
class IapService extends ChangeNotifier {
  IapService(this._adService);

  static const String removeAdsProductId = 'remove_ads';

  final AdService _adService;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  bool _storeAvailable = false;
  bool _isPurchasing = false;
  ProductDetails? _removeAdsProduct;
  String? _statusMessage;

  bool get storeAvailable => _storeAvailable;
  bool get isPurchasing => _isPurchasing;
  bool get isNoAdsOwned => _adService.noAds;
  ProductDetails? get removeAdsProduct => _removeAdsProduct;
  String get priceLabel => _removeAdsProduct?.price ?? '\$2.99';
  String? get statusMessage => _statusMessage;

  Future<void> initialize() async {
    if (kIsWeb) return;
    try {
      final iap = InAppPurchase.instance;
      _storeAvailable = await iap.isAvailable();
      if (!_storeAvailable) {
        notifyListeners();
        return;
      }

      _subscription = iap.purchaseStream.listen(
        _onPurchaseUpdated,
        onError: (Object error) {
          debugPrint('IAP stream error: $error');
          _isPurchasing = false;
          notifyListeners();
        },
      );

      final response = await iap.queryProductDetails({removeAdsProductId});
      if (response.productDetails.isNotEmpty) {
        _removeAdsProduct = response.productDetails.first;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('IAP init skipped: $e');
    }
  }

  Future<String> buyRemoveAds() async {
    if (_adService.noAds) {
      return 'คุณเปิดใช้งาน No-Ads เรียบร้อยแล้ว!';
    }
    if (!_storeAvailable || _removeAdsProduct == null) {
      return 'ยังไม่พบบัญชีร้านค้า (Store) สำหรับชำระเงินในขณะนี้';
    }

    _isPurchasing = true;
    _statusMessage = null;
    notifyListeners();

    try {
      final param = PurchaseParam(productDetails: _removeAdsProduct!);
      final started = await InAppPurchase.instance.buyNonConsumable(
        purchaseParam: param,
      );
      if (!started) {
        _isPurchasing = false;
        notifyListeners();
        return 'ไม่สามารถเริ่มการชำระเงินได้ กรุณาลองใหม่';
      }
      return 'กำลังเปิดหน้าต่างชำระเงิน...';
    } catch (e) {
      _isPurchasing = false;
      notifyListeners();
      return 'เกิดข้อผิดพลาดในการซื้อ: $e';
    }
  }

  Future<String> restorePurchases() async {
    if (!_storeAvailable) {
      return 'ไม่พบการเชื่อมต่อร้านค้า (Store) สำหรับกู้คืนการซื้อ';
    }
    try {
      await InAppPurchase.instance.restorePurchases();
      return 'ส่งคำขอกู้คืนการซื้อแล้ว หากเคยซื้อ No-Ads ระบบจะปลดล็อกให้อัตโนมัติ';
    } catch (e) {
      return 'กู้คืนการซื้อไม่สำเร็จ: $e';
    }
  }

  Future<void> _onPurchaseUpdated(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productID != removeAdsProductId) continue;

      switch (purchase.status) {
        case PurchaseStatus.pending:
          _isPurchasing = true;
          notifyListeners();
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _adService.setNoAds(true);
          _isPurchasing = false;
          _statusMessage = 'ปลดล็อก No-Ads สำเร็จ! ขอบคุณที่สนับสนุนครับ';
          notifyListeners();
        case PurchaseStatus.error:
          _isPurchasing = false;
          _statusMessage = purchase.error?.message ?? 'การซื้อไม่สำเร็จ';
          notifyListeners();
        case PurchaseStatus.canceled:
          _isPurchasing = false;
          notifyListeners();
      }

      if (purchase.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(purchase);
      }
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
