import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../constants/revenue_cat_keys.dart';
import 'error_reporter.dart';

class PurchaseService {
  PurchaseService._();
  static final instance = PurchaseService._();

  bool _initialized = false;

  Future<void> configure({String? userId}) async {
    if (kIsWeb) return;
    if (_initialized) return;

    final apiKey = Platform.isIOS
        ? RevenueCatKeys.iosApiKey
        : RevenueCatKeys.androidApiKey;

    final config = PurchasesConfiguration(apiKey);
    if (userId != null) config.appUserID = userId;

    await Purchases.configure(config);
    await Purchases.setLogLevel(LogLevel.debug);
    _initialized = true;
    debugPrint('[RC] Purchases configured. Platform: ${Platform.operatingSystem}');
  }

  Future<Offerings?> getOfferings() async {
    if (kIsWeb || !_initialized) return null;
    try {
      final offerings = await Purchases.getOfferings();
      debugPrint('[RC] Offerings keys: ${offerings.all.keys.toList()}');
      debugPrint('[RC] Current offering: ${offerings.current?.identifier}');
      debugPrint('[RC] Packages: ${offerings.current?.availablePackages.map((p) => p.identifier).toList()}');
      if (offerings.current?.availablePackages.isEmpty ?? true) {
        reportError(StateError('Offerings returned no packages'),
            flow: 'paywall', step: 'getOfferings');
      }
      return offerings;
    } catch (e, st) {
      reportError(e, stackTrace: st, flow: 'paywall', step: 'getOfferings');
      debugPrint('[RC] getOfferings ERROR: $e');
      debugPrint('[RC] StackTrace: $st');
      return null;
    }
  }

  Future<({bool success, String? error, bool cancelled})> purchasePackage(
      Package pkg) async {
    if (kIsWeb || !_initialized) {
      return (success: false, error: 'Satın alma bu platformda desteklenmiyor', cancelled: false);
    }
    try {
      final result = await Purchases.purchasePackage(pkg);
      final productId = pkg.storeProduct.identifier;
      final isPremiumProduct =
          productId.startsWith(RevenueCatKeys.subMonthlyId) ||
              productId.startsWith(RevenueCatKeys.subYearlyId);
      if (isPremiumProduct &&
          !result.customerInfo.entitlements.active
              .containsKey(RevenueCatKeys.entitlementPremium)) {
        reportError(StateError('Purchase finished without entitlement'),
            flow: 'purchase', step: 'entitlementCheck', productId: productId);
      }
      return (success: true, error: null, cancelled: false);
    } on PurchasesErrorCode catch (e, st) {
      if (e == PurchasesErrorCode.purchaseCancelledError) {
        return (success: false, error: null, cancelled: true);
      }
      reportError(e,
          stackTrace: st,
          flow: 'purchase',
          step: 'purchasePackage',
          productId: pkg.storeProduct.identifier,
          code: e.name);
      return (success: false, error: e.name, cancelled: false);
    } catch (e, st) {
      reportError(e,
          stackTrace: st,
          flow: 'purchase',
          step: 'purchasePackage',
          productId: pkg.storeProduct.identifier);
      return (success: false, error: e.toString(), cancelled: false);
    }
  }

  Future<({bool restored, bool hasPremium, String? error})> restorePurchases() async {
    if (kIsWeb || !_initialized) {
      return (restored: false, hasPremium: false, error: 'Desteklenmiyor');
    }
    try {
      // Apple 3.1.1: consumable IAP (token paketleri) restore edilemez.
      // RevenueCat.restorePurchases() sadece non-consumable + subscription döndürür.
      // Token bakiyesine burada dokunmuyoruz.
      final info = await Purchases.restorePurchases();

      final hasPremium =
          info.entitlements.active.containsKey(RevenueCatKeys.entitlementPremium);
      final hasNonConsumable = info.nonSubscriptionTransactions.isNotEmpty;

      final restored = hasPremium || hasNonConsumable;
      return (restored: restored, hasPremium: hasPremium, error: null);
    } catch (e, st) {
      reportError(e,
          stackTrace: st, flow: 'restore', step: 'restorePurchases');
      return (restored: false, hasPremium: false, error: e.toString());
    }
  }

  Future<bool> get isPremium async {
    if (kIsWeb || !_initialized) return false;
    try {
      final info = await Purchases.getCustomerInfo();
      return info.entitlements.active
          .containsKey(RevenueCatKeys.entitlementPremium);
    } catch (e, st) {
      reportError(e,
          stackTrace: st, flow: 'purchase', step: 'getCustomerInfo');
      return false;
    }
  }

  void addCustomerInfoListener(void Function(CustomerInfo) listener) {
    if (kIsWeb || !_initialized) return;
    Purchases.addCustomerInfoUpdateListener(listener);
  }

  void removeCustomerInfoListener(void Function(CustomerInfo) listener) {
    if (kIsWeb || !_initialized) return;
    Purchases.removeCustomerInfoUpdateListener(listener);
  }
}
