import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show compute;

import '../../core/security/pbkdf2.dart';
import 'backup_exceptions.dart';
import 'backup_schema.dart';

/// Minimum passphrase length the UI accepts for a new encrypted backup.
const int kMinBackupPassphraseLength = 8;

/// PBKDF2-HMAC-SHA256 iterations for new encrypted backups.
///
/// Stored in the file header, so it can be raised later while old files still
/// open. A backup is made rarely, so a slow derivation is acceptable.
const int kBackupKdfIterations = 200000;

/// Largest iteration count read from a file, so a crafted header cannot make
/// restore hang for minutes.
const int kMaxBackupKdfIterations = 2000000;

const int _formatVersion = 1;
const String _cipherName = 'aes-256-gcm';
const String _kdfName = 'pbkdf2-sha256';

/// Passphrase-based encryption for backup files.
///
/// An encrypted backup is a small JSON envelope holding the KDF parameters,
/// a random salt and nonce, and the AES-256-GCM ciphertext of the plain
/// backup JSON. The header is bound to the ciphertext as authenticated data,
/// so changing any parameter makes decryption fail.
class BackupCrypto {
  const BackupCrypto._();

  /// Whether [text] is an encrypted-backup envelope (not a plain backup).
  static bool isEncrypted(String text) {
    try {
      final decoded = jsonDecode(text);
      return decoded is Map &&
          decoded['app'] == kBackupAppId &&
          decoded['encrypted'] == true;
    } on FormatException {
      return false;
    }
  }

  /// Encrypts [plainBackupJson] and returns the envelope as a JSON string.
  static Future<String> encrypt(
    String plainBackupJson,
    String passphrase, {
    int iterations = kBackupKdfIterations,
  }) async {
    final rng = Random.secure();
    List<int> random(int n) => List<int>.generate(n, (_) => rng.nextInt(256));
    final salt = random(16);
    final nonce = random(12);

    final (cipherText, mac) = await compute(_encryptInIsolate, (
      plainBackupJson,
      passphrase,
      salt,
      nonce,
      iterations,
    ));

    return const JsonEncoder.withIndent('  ').convert({
      'app': kBackupAppId,
      'encrypted': true,
      'format': _formatVersion,
      'cipher': _cipherName,
      'kdf': _kdfName,
      'iterations': iterations,
      'salt': base64Encode(salt),
      'nonce': base64Encode(nonce),
      'ciphertext': base64Encode(cipherText),
      'mac': base64Encode(mac),
    });
  }

  /// Decrypts an envelope produced by [encrypt] and returns the plain backup.
  ///
  /// Throws [BackupFormatException] for a malformed or unsupported envelope
  /// and [BackupPassphraseException] for a wrong passphrase or tampering.
  static Future<String> decrypt(String envelopeJson, String passphrase) async {
    final env = _parseEnvelope(envelopeJson);
    final String? plain = await compute(_decryptInIsolate, (
      env.cipherText,
      env.mac,
      passphrase,
      env.salt,
      env.nonce,
      env.iterations,
    ));
    if (plain == null) throw BackupPassphraseException();
    return plain;
  }

  static _Envelope _parseEnvelope(String text) {
    final Object? root;
    try {
      root = jsonDecode(text);
    } on FormatException {
      throw BackupFormatException('Backup is not valid JSON.');
    }
    if (root is! Map || root['app'] != kBackupAppId) {
      throw BackupFormatException(
        'Unknown backup source (expected app: $kBackupAppId).',
      );
    }
    final decoded = root;
    if (decoded['encrypted'] != true ||
        decoded['format'] != _formatVersion ||
        decoded['cipher'] != _cipherName ||
        decoded['kdf'] != _kdfName) {
      throw BackupFormatException('Unsupported encrypted backup format.');
    }
    final iterations = decoded['iterations'];
    if (iterations is! int ||
        iterations < 1 ||
        iterations > kMaxBackupKdfIterations) {
      throw BackupFormatException('Invalid encryption parameters.');
    }
    List<int> bytes(String key, {required int length}) {
      final raw = decoded[key];
      try {
        if (raw is String) {
          final out = base64Decode(raw);
          if (length < 0 || out.length == length) return out;
        }
      } on FormatException {
        // Falls through to the shared error below.
      }
      throw BackupFormatException('Invalid encrypted backup field: $key.');
    }

    return _Envelope(
      iterations: iterations,
      salt: bytes('salt', length: 16),
      nonce: bytes('nonce', length: 12),
      cipherText: bytes('ciphertext', length: -1),
      mac: bytes('mac', length: 16),
    );
  }
}

class _Envelope {
  const _Envelope({
    required this.iterations,
    required this.salt,
    required this.nonce,
    required this.cipherText,
    required this.mac,
  });

  final int iterations;
  final List<int> salt;
  final List<int> nonce;
  final List<int> cipherText;
  final List<int> mac;
}

/// The header fields that must not change between encrypt and decrypt.
List<int> _aad(int iterations) => utf8.encode(
  '$kBackupAppId|$_formatVersion|$_cipherName|$_kdfName|$iterations',
);

SecretKey _deriveKey(String passphrase, List<int> salt, int iterations) =>
    SecretKey(pbkdf2Sha256(utf8.encode(passphrase), salt, iterations));

Future<(List<int>, List<int>)> _encryptInIsolate(
  (String, String, List<int>, List<int>, int) args,
) async {
  final (plain, passphrase, salt, nonce, iterations) = args;
  final box = await AesGcm.with256bits().encrypt(
    utf8.encode(plain),
    secretKey: _deriveKey(passphrase, salt, iterations),
    nonce: nonce,
    aad: _aad(iterations),
  );
  return (box.cipherText, box.mac.bytes);
}

/// Returns null when authentication fails (wrong passphrase or tampering).
Future<String?> _decryptInIsolate(
  (List<int>, List<int>, String, List<int>, List<int>, int) args,
) async {
  final (cipherText, mac, passphrase, salt, nonce, iterations) = args;
  try {
    final plain = await AesGcm.with256bits().decrypt(
      SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
      secretKey: _deriveKey(passphrase, salt, iterations),
      aad: _aad(iterations),
    );
    return utf8.decode(plain);
  } on SecretBoxAuthenticationError {
    return null;
  } on FormatException {
    // Authenticated but not UTF-8: treat like a damaged file.
    return null;
  }
}
