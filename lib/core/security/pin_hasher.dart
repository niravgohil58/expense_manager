import 'dart:convert';
import 'dart:math';

import 'pbkdf2.dart';

/// PBKDF2-HMAC-SHA256 iterations for newly stored PINs.
///
/// The count is stored with every hash, so it can be raised later without
/// invalidating existing PINs.
const int kPinHashIterations = 50000;

const String _scheme = 'pbkdf2-sha256';
const String _separator = r'$';

/// Derives and checks PIN hashes.
///
/// A PIN has few possible values, so the hash only slows down an attacker who
/// already holds the stored value; the attempt lockout is the main defence.
/// Both are used together on purpose.
class PinHasher {
  const PinHasher._();

  /// Returns `pbkdf2-sha256$<iterations>$<salt>$<hash>` (salt/hash base64).
  ///
  /// CPU-heavy: call it from a background isolate (`compute`) on the UI path.
  static String hash(
    String pin, {
    int iterations = kPinHashIterations,
    List<int>? salt,
  }) {
    final saltBytes = salt ?? _randomSalt();
    final derived = pbkdf2Sha256(utf8.encode(pin), saltBytes, iterations);
    return [
      _scheme,
      '$iterations',
      base64Encode(saltBytes),
      base64Encode(derived),
    ].join(_separator);
  }

  /// Whether [pin] matches [stored]; false for any malformed [stored] value.
  static bool verify(String pin, String stored) {
    final parts = stored.split(_separator);
    if (parts.length != 4 || parts[0] != _scheme) return false;
    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations < 1) return false;
    final List<int> salt;
    final List<int> expected;
    try {
      salt = base64Decode(parts[2]);
      expected = base64Decode(parts[3]);
    } on FormatException {
      return false;
    }
    final actual = pbkdf2Sha256(utf8.encode(pin), salt, iterations);
    return constantTimeEquals(actual, expected);
  }

  /// Whether [stored] is in the current format with at least the current cost.
  static bool isCurrent(String stored) {
    final parts = stored.split(_separator);
    if (parts.length != 4 || parts[0] != _scheme) return false;
    return (int.tryParse(parts[1]) ?? 0) >= kPinHashIterations;
  }

  /// Compares in time independent of where the first difference is.
  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static List<int> _randomSalt() {
    final rng = Random.secure();
    return List<int>.generate(16, (_) => rng.nextInt(256));
  }
}
