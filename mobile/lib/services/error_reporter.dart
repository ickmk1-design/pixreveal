import 'dart:async';
import 'dart:io' show SocketException;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:sentry_flutter/sentry_flutter.dart';

/// Sentry istemci DSN'i. Gizli değildir; uygulama paketinde zaten görünür.
const String _kSentryDsn = String.fromEnvironment(
  'SENTRY_DSN',
  defaultValue: 'https://f4308d705e3eb904427626ae31201372@o4511670949642240.ingest.de.sentry.io/4512669498277968',
);

/// Yalnız release derlemesinde başlar. Hata verirse uygulama açılışını engellemez.
Future<void> initSentry() async {
  if (!kReleaseMode || kIsWeb || _kSentryDsn.isEmpty) return;
  try {
    await SentryFlutter.init((options) {
      options.dsn = _kSentryDsn;
      options.environment = 'production';
      options.sendDefaultPii = false;
      options.tracesSampleRate = 0.1;
    }).timeout(const Duration(seconds: 3));
  } catch (e) {
    debugPrint('[Sentry] init failed: $e');
  }
}

/// Mağaza penceresini kapatmak ve onay bekleyen ödeme hata sayılmaz.
@visibleForTesting
bool isUserCancel(Object error, String flow) {
  if (error is! PlatformException) return false;
  final details = error.details;
  if (details is Map && details['userCancelled'] == true) return true;
  // RevenueCat: '1' = purchaseCancelledError, '20' = paymentPendingError.
  final isStore =
      flow == 'purchase' || flow == 'restore' || flow == 'paywall';
  return isStore && (error.code == '1' || error.code == '20');
}

/// Yakalanan hatayı Sentry'ye gönderir; asla hata fırlatmaz.
/// [flow]: purchase | restore | paywall | auth. [step]: sabit kısa metin.
void reportError(
  Object error, {
  StackTrace? stackTrace,
  required String flow,
  required String step,
  String? productId,
  String? code,
}) {
  try {
    if (isUserCancel(error, flow)) return;
    final details = error is PlatformException ? error.details : null;
    final readable = details is Map ? details['readableErrorCode'] : null;
    // RevenueCat: 10 = networkError, 35 = offlineConnectionError.
    final offline = error is SocketException ||
        error is TimeoutException ||
        (error is PlatformException &&
            (error.code == '10' || error.code == '35'));
    unawaited(Sentry.captureException(
      error,
      stackTrace: stackTrace,
      withScope: (scope) {
        scope.level = offline ? SentryLevel.warning : SentryLevel.error;
        scope.setTag('flow', flow);
        scope.setTag('step', step);
        scope.setTag('platform', defaultTargetPlatform.name);
        scope.setTag('error_code',
            code ?? (error is PlatformException ? error.code : 'none'));
        if (productId != null) scope.setTag('product_id', productId);
        if (readable != null) scope.setTag('readable_code', '$readable');
      },
    ));
  } catch (_) {
    // Hata bildirimi uygulamayı asla bozmamalı.
  }
}
