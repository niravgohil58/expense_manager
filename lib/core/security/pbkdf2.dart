import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// RFC 8018 PBKDF2 with HMAC-SHA256, producing one 32-byte block.
///
/// CPU-heavy: call it from a background isolate (`compute`) on the UI path.
List<int> pbkdf2Sha256(List<int> password, List<int> salt, int iterations) {
  final hmac = Hmac(sha256, password);
  final block = Uint8List.fromList([...salt, 0, 0, 0, 1]);
  var u = hmac.convert(block).bytes;
  final result = List<int>.of(u);
  for (var i = 1; i < iterations; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < result.length; j++) {
      result[j] ^= u[j];
    }
  }
  return result;
}
