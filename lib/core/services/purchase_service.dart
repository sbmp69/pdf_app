import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PurchaseService {
  PurchaseService._();
  static final PurchaseService instance = PurchaseService._();

  static const String monthlyProductId = 'pro_monthly';
  static const String yearlyProductId = 'pro_yearly';
  static const Set<String> _productIds = {monthlyProductId, yearlyProductId};
  static const String _proPrefKey = 'is_pro_user';

  final InAppPurchase _iap = InAppPurchase.instance;
  final ValueNotifier<bool> isProNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<List<ProductDetails>> productsNotifier =
      ValueNotifier<List<ProductDetails>>([]);

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  bool _isAvailable = false;

  bool get isPro => isProNotifier.value;
  bool get isAvailable => _isAvailable;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    isProNotifier.value = prefs.getBool(_proPrefKey) ?? false;

    _isAvailable = await _iap.isAvailable();
    if (!_isAvailable) return;

    _subscription?.cancel();
    _subscription = _iap.purchaseStream.listen(
      _onPurchaseUpdate,
      onDone: () => _subscription?.cancel(),
      onError: (error) => debugPrint('IAP stream error: $error'),
    );

    await loadProducts();
  }

  Future<void> loadProducts() async {
    if (!_isAvailable) return;
    final response = await _iap.queryProductDetails(_productIds);
    if (response.error != null) {
      debugPrint('IAP query error: ${response.error}');
      return;
    }
    productsNotifier.value = response.productDetails;
  }

  Future<bool> buyProduct(ProductDetails product) async {
    if (!_isAvailable) return false;
    final purchaseParam = PurchaseParam(productDetails: product);
    return _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  Future<void> restorePurchases() async {
    if (!_isAvailable) return;
    await _iap.restorePurchases();
  }

  Future<void> _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        await _setPro(true);
      } else if (purchase.status == PurchaseStatus.error) {
        debugPrint('IAP purchase error: ${purchase.error}');
      }

      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }
    }
  }

  Future<void> _setPro(bool value) async {
    isProNotifier.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_proPrefKey, value);
  }

  void dispose() {
    _subscription?.cancel();
    isProNotifier.dispose();
    productsNotifier.dispose();
  }
}
