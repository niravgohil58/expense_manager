import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:expense_app/core/database/database_helper.dart';
import 'package:expense_app/data/backup/backup_service.dart';
import 'package:expense_app/data/models/category_model.dart';
import 'package:expense_app/data/repositories/account_repository.dart';
import 'package:expense_app/data/repositories/expense_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await DatabaseHelper.resetForTesting(deleteFile: true);
  });

  test('backup JSON survives export → wipe expenses → import', () async {
    final helper = DatabaseHelper.instance;
    final backup = BackupService(helper);
    final expenseRepo = ExpenseRepository();

    final db = await helper.database;
    final catRows = await db.query('categories', where: 'id = ?', whereArgs: ['food']);
    expect(catRows, isNotEmpty);
    final food = Category.fromMap(catRows.first);

    await AccountRepository().updateBalance('cash', 100);

    await expenseRepo.addExpense(
      amount: 42.5,
      category: food,
      accountId: 'cash',
      date: DateTime.utc(2025, 6, 1),
      note: 'test meal',
    );

    final payload = await backup.buildBackupPayload();
    final json = backup.encodePrettyJson(payload);

    await db.delete('expenses');

    expect(await expenseRepo.getAllExpenses(), isEmpty);

    await backup.importFromJsonString(json);

    final restored = await expenseRepo.getAllExpenses();
    expect(restored, hasLength(1));
    expect(restored.single.amount, 42.5);
    expect(restored.single.note, 'test meal');
  });

  test('import drops unknown columns and dangling receipt paths', () async {
    final helper = DatabaseHelper.instance;
    final backup = BackupService(helper);
    final db = await helper.database;
    final catRows = await db.query('categories', where: 'id = ?', whereArgs: ['food']);
    final food = Category.fromMap(catRows.first);
    await AccountRepository().updateBalance('cash', 100);
    await ExpenseRepository().addExpense(
      amount: 10,
      category: food,
      accountId: 'cash',
      date: DateTime.utc(2025, 6, 1),
      attachmentPath: '/nonexistent/receipt.jpg',
    );

    final payload = await backup.buildBackupPayload();
    final expenses = (payload['expenses'] as List)
        .map((r) => {...(r as Map<String, dynamic>), 'futureColumn': 'x'})
        .toList();
    payload['expenses'] = expenses;

    await backup.importReplaceAll(payload);

    final rows = await db.query('expenses');
    expect(rows, hasLength(1));
    expect(rows.single.containsKey('futureColumn'), isFalse);
    expect(rows.single['attachmentPath'], isNull);
  });

  test('import rejects a row missing a required column and keeps old data',
      () async {
    final helper = DatabaseHelper.instance;
    final backup = BackupService(helper);
    final db = await helper.database;
    final payload = await backup.buildBackupPayload();
    payload['accounts'] = [
      {'id': 'x', 'name': 'Broken'},
    ];

    await expectLater(
      backup.importReplaceAll(payload),
      throwsA(isA<BackupFormatException>()),
    );
    final accounts = await db.query('accounts');
    expect(accounts.map((a) => a['id']), contains('cash'));
  });

  test('hasUserData ignores seeded rows and detects real entries', () async {
    final helper = DatabaseHelper.instance;
    expect(await helper.hasUserData(), isFalse);
    await AccountRepository().updateBalance('cash', 5);
    expect(await helper.hasUserData(), isTrue);
  });
}
