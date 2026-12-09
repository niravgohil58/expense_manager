import 'dart:convert';

import 'package:expense_app/core/security/pin_hasher.dart';
import 'package:flutter_test/flutter_test.dart';

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('matches the RFC 7914 PBKDF2-HMAC-SHA256 test vector', () {
    // P = "passwd", S = "salt", c = 1, dkLen = 32.
    final stored = PinHasher.hash(
      'passwd',
      iterations: 1,
      salt: utf8.encode('salt'),
    );
    final hash = base64Decode(stored.split(r'$')[3]);
    expect(
      _hex(hash),
      '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc',
    );
  });

  test('verifies the right PIN and rejects a wrong one', () {
    final stored = PinHasher.hash('2468', iterations: 10);
    expect(PinHasher.verify('2468', stored), isTrue);
    expect(PinHasher.verify('2469', stored), isFalse);
    expect(PinHasher.verify('', stored), isFalse);
  });

  test('same PIN gets a different salt every time', () {
    expect(
      PinHasher.hash('1234', iterations: 2),
      isNot(PinHasher.hash('1234', iterations: 2)),
    );
  });

  test('malformed stored values never verify', () {
    const bad = [
      '',
      'x',
      r'pbkdf2-sha256$0$AA==$AA==',
      r'pbkdf2-sha256$5$%%%$AA==',
      r'other$5$AA==$AA==',
    ];
    for (final value in bad) {
      expect(PinHasher.verify('1234', value), isFalse, reason: value);
    }
  });

  test('isCurrent flags hashes below the current cost', () {
    expect(
      PinHasher.isCurrent(PinHasher.hash('1234', iterations: 10)),
      isFalse,
    );
    expect(PinHasher.isCurrent(PinHasher.hash('1234')), isTrue);
  });
}
