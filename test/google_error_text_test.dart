import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_wallet/modules/auth/services/auth_service.dart';

void main() {
  test('Google sign-in errors show Google\'s code', () {
    expect(
      googleErrorText(PlatformException(code: 'sign_in_failed', message: 'com.google.android.gms.common.api.ApiException: 10: ')),
      'Google sign-in failed (code 10). Please try again.',
    );
    expect(googleErrorText(PlatformException(code: 'sign_in_failed', message: 'c2: 10: ')), 'Google sign-in failed (code 10). Please try again.');
    expect(googleErrorText(PlatformException(code: 'sign_in_failed', message: 'm2: 12500: ')), 'Google sign-in failed (code 12500). Please try again.');
    expect(googleErrorText(PlatformException(code: 'sign_in_failed')), 'Google sign-in failed (sign_in_failed). Please try again.');
    expect(googleErrorText(PlatformException(code: 'network_error')), contains('No connection'));
  });
}
