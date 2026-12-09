import 'dart:convert';

import 'package:expense_app/core/database/database_helper.dart';
import 'package:expense_app/data/backup/backup_crypto.dart';
import 'package:expense_app/data/backup/backup_service.dart';
import 'package:expense_app/data/repositories/account_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Low cost so the suite stays fast; the real default is far higher.
const _fast = 1000;

Future<Map<String, dynamic>> _envelope(String plain, String pass) async =>
    jsonDecode(await BackupCrypto.encrypt(plain, pass, iterations: _fast))
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BackupCrypto', () {
    const plain = '{"app":"expense_app","note":"Café ₹ секрет 🔒"}';

    test('round-trips, including non-ASCII text and passphrase', () async {
      const pass = 'pässwörd ✓ 123';
      final enc = await BackupCrypto.encrypt(plain, pass, iterations: _fast);
      expect(await BackupCrypto.decrypt(enc, pass), plain);
    });

    test('output is an envelope that hides the contents', () async {
      final enc = await BackupCrypto.encrypt(
        plain,
        'hunter2hunter2',
        iterations: _fast,
      );
      expect(BackupCrypto.isEncrypted(enc), isTrue);
      expect(enc, isNot(contains('secret')));
      expect(enc, isNot(contains('Caf')));
      final env = jsonDecode(enc) as Map<String, dynamic>;
      expect(env['cipher'], 'aes-256-gcm');
      expect(env['kdf'], 'pbkdf2-sha256');
      expect(env['iterations'], _fast);
    });

    test('every encryption uses a fresh salt and nonce', () async {
      final a = await _envelope(plain, 'samepassphrase');
      final b = await _envelope(plain, 'samepassphrase');
      expect(a['salt'], isNot(b['salt']));
      expect(a['nonce'], isNot(b['nonce']));
      expect(a['ciphertext'], isNot(b['ciphertext']));
    });

    test('a wrong passphrase is rejected', () async {
      final enc = await BackupCrypto.encrypt(
        plain,
        'correct horse',
        iterations: _fast,
      );
      await expectLater(
        BackupCrypto.decrypt(enc, 'correct horsE'),
        throwsA(isA<BackupPassphraseException>()),
      );
      await expectLater(
        BackupCrypto.decrypt(enc, ''),
        throwsA(isA<BackupPassphraseException>()),
      );
    });

    test('any tampering with the file is detected', () async {
      const pass = 'correct horse';
      final env = await _envelope(plain, pass);

      Future<void> expectRejected(String field, Object? value) async {
        final copy = {...env, field: value};
        await expectLater(
          BackupCrypto.decrypt(jsonEncode(copy), pass),
          throwsA(isA<BackupPassphraseException>()),
          reason: field,
        );
      }

      List<int> flipFirstByte(String b64) {
        final bytes = base64Decode(b64);
        bytes[0] ^= 1;
        return bytes;
      }

      await expectRejected(
        'ciphertext',
        base64Encode(flipFirstByte(env['ciphertext'] as String)),
      );
      await expectRejected(
        'mac',
        base64Encode(flipFirstByte(env['mac'] as String)),
      );
      await expectRejected(
        'nonce',
        base64Encode(flipFirstByte(env['nonce'] as String)),
      );
      await expectRejected(
        'salt',
        base64Encode(flipFirstByte(env['salt'] as String)),
      );
      // A different cost changes the key, so this fails as well.
      await expectRejected('iterations', _fast + 1);
    });

    test('malformed or unsupported envelopes are format errors', () async {
      final env = await _envelope(plain, 'correct horse');

      Future<void> expectFormatError(String text, {String? reason}) =>
          expectLater(
            BackupCrypto.decrypt(text, 'correct horse'),
            throwsA(isA<BackupFormatException>()),
            reason: reason,
          );

      await expectFormatError('not json', reason: 'not json');
      await expectFormatError('[]', reason: 'not an object');
      await expectFormatError(
        jsonEncode({...env, 'app': 'other'}),
        reason: 'wrong app',
      );
      await expectFormatError(
        jsonEncode({...env, 'cipher': 'rot13'}),
        reason: 'cipher',
      );
      await expectFormatError(
        jsonEncode({...env, 'kdf': 'md5'}),
        reason: 'kdf',
      );
      await expectFormatError(
        jsonEncode({...env, 'format': 99}),
        reason: 'format',
      );
      await expectFormatError(
        jsonEncode({...env, 'iterations': 0}),
        reason: 'zero iterations',
      );
      await expectFormatError(
        jsonEncode({...env, 'iterations': kMaxBackupKdfIterations + 1}),
        reason: 'iterations above the cap',
      );
      await expectFormatError(
        jsonEncode({...env, 'salt': '%%%'}),
        reason: 'bad base64',
      );
      await expectFormatError(
        jsonEncode({...env, 'salt': 'AAAA'}),
        reason: 'short salt',
      );
      await expectFormatError(
        jsonEncode({...env}..remove('ciphertext')),
        reason: 'missing field',
      );
    });

    test('isEncrypted is false for plain backups and non-JSON', () {
      expect(
        BackupCrypto.isEncrypted('{"app":"expense_app","accounts":[]}'),
        isFalse,
      );
      expect(BackupCrypto.isEncrypted('garbage'), isFalse);
      expect(BackupCrypto.isEncrypted('[]'), isFalse);
      expect(
        BackupCrypto.isEncrypted('{"app":"other","encrypted":true}'),
        isFalse,
      );
    });
  });

  group('BackupService with an encrypted file', () {
    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() => DatabaseHelper.resetForTesting(deleteFile: true));
    tearDownAll(() => DatabaseHelper.resetForTesting(deleteFile: true));

    Future<String> encryptedBackup(String pass) async {
      final svc = BackupService(DatabaseHelper.instance);
      final plain = svc.encodePrettyJson(await svc.buildBackupPayload());
      return BackupCrypto.encrypt(plain, pass, iterations: _fast);
    }

    test('restores with the right passphrase', () async {
      final svc = BackupService(DatabaseHelper.instance);
      await AccountRepository().updateBalance('cash', 12.34);
      final file = await encryptedBackup('correct horse');

      await AccountRepository().updateBalance('cash', 0);
      await svc.importFromJsonString(file, passphrase: 'correct horse');

      final cash = await AccountRepository().getAccountById('cash');
      expect(cash!.balance, 12.34);
    });

    test(
      'refuses without a passphrase or with a wrong one, keeping data',
      () async {
        final svc = BackupService(DatabaseHelper.instance);
        await AccountRepository().updateBalance('cash', 12.34);
        final file = await encryptedBackup('correct horse');
        await AccountRepository().updateBalance('cash', 99);

        await expectLater(
          svc.importFromJsonString(file),
          throwsA(
            isA<BackupPassphraseException>().having(
              (e) => e.missing,
              'missing',
              true,
            ),
          ),
        );
        await expectLater(
          svc.importFromJsonString(file, passphrase: 'wrong passphrase'),
          throwsA(
            isA<BackupPassphraseException>().having(
              (e) => e.missing,
              'missing',
              false,
            ),
          ),
        );
        final cash = await AccountRepository().getAccountById('cash');
        expect(cash!.balance, 99);
      },
    );

    test('plain backups still import and ignore a passphrase', () async {
      final svc = BackupService(DatabaseHelper.instance);
      await AccountRepository().updateBalance('cash', 7);
      final plain = svc.encodePrettyJson(await svc.buildBackupPayload());
      await AccountRepository().updateBalance('cash', 0);

      await svc.importFromJsonString(plain, passphrase: 'ignored');

      expect((await AccountRepository().getAccountById('cash'))!.balance, 7);
    });
  });
}
