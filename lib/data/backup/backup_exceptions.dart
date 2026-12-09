/// Thrown when backup JSON is invalid or incompatible.
class BackupFormatException implements Exception {
  BackupFormatException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Thrown when an encrypted backup cannot be opened with the given passphrase.
///
/// AES-GCM cannot tell a wrong passphrase from a modified file, so one
/// exception covers both. [missing] is true when no passphrase was supplied.
class BackupPassphraseException implements Exception {
  BackupPassphraseException({this.missing = false});

  final bool missing;

  @override
  String toString() => missing
      ? 'This backup is encrypted; a passphrase is required.'
      : 'Wrong passphrase, or the backup file was changed.';
}
