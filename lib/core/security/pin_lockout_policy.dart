/// Wrong PINs allowed before the first lockout.
const int kPinFreeAttempts = 5;

/// How long to block PIN entry after [failures] consecutive wrong PINs.
///
/// Free for the first [kPinFreeAttempts] - 1 failures, 30 s at the 5th, then
/// doubling with every further failure up to 15 minutes. Returns null when
/// no lockout applies.
Duration? pinLockoutFor(int failures) {
  if (failures < kPinFreeAttempts) return null;
  const base = Duration(seconds: 30);
  const cap = Duration(minutes: 15);
  final doublings = (failures - kPinFreeAttempts).clamp(0, 10);
  final lockout = base * (1 << doublings);
  return lockout > cap ? cap : lockout;
}
