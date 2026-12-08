import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:expense_app/core/database/database_helper.dart';
import 'package:expense_app/core/errors/app_exceptions.dart';
import 'package:expense_app/data/models/account_model.dart';
import 'package:expense_app/data/models/category_model.dart';
import 'package:expense_app/data/models/income_model.dart';
import 'package:expense_app/data/repositories/account_repository.dart';
import 'package:expense_app/data/repositories/expense_repository.dart';
import 'package:expense_app/data/repositories/income_repository.dart';

Future<double> _cash() async =>
    (await AccountRepository().getAccountById('cash'))!.balance;

Future<Category> _food() async {
  final db = await DatabaseHelper.instance.database;
  final rows = await db.query('categories', where: 'id = ?', whereArgs: ['food']);
  return Category.fromMap(rows.first);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await DatabaseHelper.resetForTesting(deleteFile: true);
  });

  test('deleting income that was already spent is allowed', () async {
    final incomes = IncomeRepository();
    final now = DateTime.now();
    await incomes.addIncome(Income(
      id: 'i1',
      amount: 100,
      category: 'Salary',
      accountId: 'cash',
      date: now,
      createdAt: now,
    ));
    await ExpenseRepository().addExpense(
      amount: 80,
      category: await _food(),
      accountId: 'cash',
      date: now,
    );

    await incomes.deleteIncomeWithLedger('i1');
    expect(await _cash(), -80);
  });

  test('expense edit reverts the stored amount, not a stale copy', () async {
    await AccountRepository().updateBalance('cash', 100);
    final repo = ExpenseRepository();
    final added = await repo.addExpense(
      amount: 30,
      category: await _food(),
      accountId: 'cash',
      date: DateTime.now(),
    );
    final stored = (await repo.getExpenseById(added.id))!;
    // Simulate a stale in-memory list: edit applied twice from the same copy.
    await repo.updateExpenseWithLedger(stored.copyWith(amount: 50));
    await repo.updateExpenseWithLedger(stored.copyWith(amount: 50));
    expect(await _cash(), 50);
  });

  test('balance writes are rounded to cents', () async {
    final accounts = AccountRepository();
    await accounts.updateBalance('cash', 0.1);
    final db = await DatabaseHelper.instance.database;
    await db.transaction(
      (txn) => accounts.applyBalanceDeltaTxn(txn, 'cash', 0.2),
    );
    expect(await _cash(), 0.3);
  });

  group('deleteAccount', () {
    test('refuses the Cash account', () async {
      await expectLater(
        AccountRepository().deleteAccount('cash'),
        throwsA(isA<AccountInUseException>()),
      );
    });

    test('refuses an account that has records', () async {
      final accounts = AccountRepository();
      await accounts.addAccount(name: 'Bank', type: AccountType.bank, balance: 0);
      final bank = (await accounts.getAllAccounts())
          .firstWhere((a) => a.name == 'Bank');
      await accounts.updateBalance(bank.id, 10);
      await ExpenseRepository().addExpense(
        amount: 10,
        category: await _food(),
        accountId: bank.id,
        date: DateTime.now(),
      );
      await expectLater(
        accounts.deleteAccount(bank.id),
        throwsA(isA<AccountInUseException>()),
      );
    });

    test('deletes an empty account', () async {
      final accounts = AccountRepository();
      await accounts.addAccount(name: 'Spare', type: AccountType.bank, balance: 0);
      final spare = (await accounts.getAllAccounts())
          .firstWhere((a) => a.name == 'Spare');
      await accounts.deleteAccount(spare.id);
      expect(await accounts.getAccountById(spare.id), isNull);
    });
  });

  test('legacy category names are rewritten to ids', () async {
    final db = await DatabaseHelper.instance.database;
    await db.execute('PRAGMA foreign_keys = OFF');
    final now = DateTime.now().toIso8601String();
    await db.insert('expenses', {
      'id': 'legacy',
      'amount': 5,
      'category': 'FOOD',
      'accountId': 'cash',
      'date': now,
      'createdAt': now,
    });
    await db.execute('PRAGMA foreign_keys = ON');

    await DatabaseHelper.normalizeLegacyExpenseCategories(db);

    final row = (await db.query('expenses', where: 'id = ?', whereArgs: ['legacy'])).single;
    expect(row['category'], 'food');
    final loaded = await ExpenseRepository().getExpenseById('legacy');
    expect(loaded!.category.name, 'Food');
  });

  test('upgrading a v5 database adds indexes and fixes legacy categories',
      () async {
    final db = await DatabaseHelper.instance.database;
    for (final name in [
      'idx_expenses_date',
      'idx_expenses_account',
      'idx_expenses_category',
      'idx_incomes_date',
      'idx_incomes_account',
      'idx_transfers_date',
      'idx_udhar_settlements_udhar',
    ]) {
      await db.execute('DROP INDEX $name');
    }
    await db.execute('PRAGMA foreign_keys = OFF');
    final now = DateTime.now().toIso8601String();
    await db.insert('expenses', {
      'id': 'old',
      'amount': 1,
      'category': 'Travel',
      'accountId': 'cash',
      'date': now,
      'createdAt': now,
    });
    await db.execute('PRAGMA user_version = 5');
    await DatabaseHelper.resetForTesting();

    final upgraded = await DatabaseHelper.instance.database;
    expect(await upgraded.getVersion(), 6);
    final indexes = await upgraded.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index' AND name LIKE 'idx_%'",
    );
    expect(indexes, hasLength(7));
    final row = (await upgraded.query('expenses', where: 'id = ?', whereArgs: ['old'])).single;
    expect(row['category'], 'travel');
  });
}
