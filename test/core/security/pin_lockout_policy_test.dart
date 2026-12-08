import 'package:flutter_test/flutter_test.dart';

import 'package:expense_app/core/security/pin_lockout_policy.dart';

void main() {
  test('first four wrong PINs are free', () {
    for (var i = 0; i < kPinFreeAttempts; i++) {
      expect(pinLockoutFor(i), isNull);
    }
  });

  test('lockout starts at 30s and doubles', () {
    expect(pinLockoutFor(5), const Duration(seconds: 30));
    expect(pinLockoutFor(6), const Duration(minutes: 1));
    expect(pinLockoutFor(7), const Duration(minutes: 2));
  });

  test('lockout is capped at 15 minutes', () {
    expect(pinLockoutFor(10), const Duration(minutes: 15));
    expect(pinLockoutFor(1000), const Duration(minutes: 15));
  });
}
