/// Thrown when an operation would leave an account balance negative.
class InsufficientBalanceException implements Exception {
  final String message;

  InsufficientBalanceException([this.message = 'Insufficient balance']);

  @override
  String toString() => message;
}

/// Thrown when deleting an account that still has records or money in it.
class AccountInUseException implements Exception {
  final String message;

  AccountInUseException([
    this.message =
        'This account has transactions or a balance and cannot be deleted.',
  ]);

  @override
  String toString() => message;
}
