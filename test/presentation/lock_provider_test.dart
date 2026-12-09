import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:expense_app/core/preferences/app_preferences.dart';
import 'package:expense_app/core/security/pin_hasher.dart';
import 'package:expense_app/presentation/providers/lock_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, String> store;

  setUp(() async {
    store = {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          final args = (call.arguments as Map?)?.cast<String, Object?>() ?? {};
          final key = args['key'] as String?;
          switch (call.method) {
            case 'write':
              store[key!] = args['value'] as String;
              return null;
            case 'read':
              return store[key];
            case 'delete':
              store.remove(key);
              return null;
            case 'containsKey':
              return store.containsKey(key);
            case 'readAll':
              return Map<String, String>.of(store);
            default:
              return null;
          }
        });
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  Future<LockProvider> newProvider() async {
    final prefs = AppPreferences(await SharedPreferences.getInstance());
    final lock = LockProvider(prefs);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return lock;
  }

  test('setPin stores a PBKDF2 record and no legacy hash', () async {
    final lock = await newProvider();
    await lock.setPin('4821');

    expect(PinHasher.isCurrent(store['app_pin_hash_v2']!), isTrue);
    expect(store.containsKey('app_pin_sha256_b64'), isFalse);
    expect(store['app_pin_hash_v2'], isNot(contains('4821')));
    expect(await lock.hasStoredPin(), isTrue);
  });

  test('right PIN unlocks, wrong PIN counts down then locks out', () async {
    final lock = await newProvider();
    await lock.setPin('4821');
    lock.lockNow();

    expect(await lock.attemptUnlock('1111'), isA<PinWrong>());
    expect(lock.sessionUnlocked, isFalse);
    for (var i = 0; i < 3; i++) {
      await lock.attemptUnlock('1111');
    }
    expect(await lock.attemptUnlock('1111'), isA<PinLockedOut>());
    // Even the correct PIN is refused while locked out.
    expect(await lock.attemptUnlock('4821'), isA<PinLockedOut>());
    expect(lock.sessionUnlocked, isFalse);
  });

  test('correct PIN unlocks and clears the failure counter', () async {
    final lock = await newProvider();
    await lock.setPin('4821');
    lock.lockNow();
    await lock.attemptUnlock('0000');

    expect(await lock.attemptUnlock('4821'), isA<PinUnlocked>());
    expect(lock.sessionUnlocked, isTrue);
    expect(store['app_pin_failed_attempts'], '0');
  });

  test('legacy salted SHA-256 PIN still works and is upgraded', () async {
    final salt = base64Encode(List<int>.generate(16, (i) => i));
    final legacy = base64Encode(
      sha256.convert([...base64Decode(salt), ...utf8.encode('4821')]).bytes,
    );
    store['app_pin_salt_b64'] = salt;
    store['app_pin_sha256_b64'] = legacy;
    SharedPreferences.setMockInitialValues({'app_lock_enabled': true});

    final lock = await newProvider();
    expect(await lock.verifyPin('0000'), isFalse);
    expect(store.containsKey('app_pin_hash_v2'), isFalse);

    expect(await lock.verifyPin('4821'), isTrue);
    expect(PinHasher.isCurrent(store['app_pin_hash_v2']!), isTrue);
    expect(store.containsKey('app_pin_sha256_b64'), isFalse);
    expect(store.containsKey('app_pin_salt_b64'), isFalse);
    // The upgraded record verifies on its own.
    expect(await lock.verifyPin('4821'), isTrue);
    expect(await lock.verifyPin('0000'), isFalse);
  });

  test('legacy unsalted SHA-256 PIN is upgraded too', () async {
    store['app_pin_sha256_b64'] = base64Encode(
      sha256.convert(utf8.encode('4821')).bytes,
    );

    final lock = await newProvider();
    expect(await lock.verifyPin('4821'), isTrue);
    expect(PinHasher.isCurrent(store['app_pin_hash_v2']!), isTrue);
    expect(store.containsKey('app_pin_sha256_b64'), isFalse);
  });

  test('a cheaper stored hash is re-hashed at the current cost', () async {
    store['app_pin_hash_v2'] = PinHasher.hash('4821', iterations: 10);

    final lock = await newProvider();
    expect(await lock.verifyPin('4821'), isTrue);
    expect(PinHasher.isCurrent(store['app_pin_hash_v2']!), isTrue);
  });

  test('clearPinAndDisable removes every stored hash', () async {
    final lock = await newProvider();
    await lock.setPin('4821');
    await lock.clearPinAndDisable();

    expect(store.containsKey('app_pin_hash_v2'), isFalse);
    expect(await lock.hasStoredPin(), isFalse);
  });

  test(
    'rejects a PIN shorter than 4 digits without storing anything',
    () async {
      final lock = await newProvider();
      await expectLater(lock.setPin('123'), throwsArgumentError);
      expect(store, isEmpty);
    },
  );
}
