import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixreveal/services/error_reporter.dart';

void main() {
  test('kullanıcı iptali bildirilmez, gerçek hata bildirilir', () {
    expect(isUserCancel(PlatformException(code: '1'), 'purchase'), isTrue);
    expect(isUserCancel(PlatformException(code: '1'), 'auth'), isFalse);
    expect(
        isUserCancel(
            PlatformException(code: '0', details: {'userCancelled': true}),
            'purchase'),
        isTrue);
    expect(isUserCancel(PlatformException(code: '20'), 'purchase'), isTrue);
    expect(isUserCancel(PlatformException(code: '2'), 'purchase'), isFalse);
    expect(isUserCancel(StateError('x'), 'purchase'), isFalse);
  });

  test('Sentry başlamadan çağrılınca hata fırlatmaz', () {
    expect(() => reportError(StateError('x'), flow: 'purchase', step: 't'),
        returnsNormally);
  });
}
