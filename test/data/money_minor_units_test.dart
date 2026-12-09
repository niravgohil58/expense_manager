import 'package:expense_app/core/database/database_helper.dart';
import 'package:expense_app/core/money/money.dart';
import 'package:expense_app/data/backup/backup_service.dart';
import 'package:expense_app/data/models/category_model.dart';
import 'package:expense_app/data/models/income_model.dart';
import 'package:expense_app/data/models/udhar_model.dart';
import 'package:expense_app/data/query/expense_filters.dart';
import 'package:expense_app/data/repositories/account_repository.dart';
import 'package:expense_app/data/repositories/budget_repository.dart';
import 'package:expense_app/data/repositories/expense_repository.dart';
import 'package:expense_app/data/repositories/income_repository.dart';
import 'package:expense_app/data/repositories/udhar_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Category> _food() async {
  final db = await DatabaseHelper.instance.database;
  final rows = await db.query(
    'categories',
    where: 'id = ?',
    whereArgs: ['food'],
  );
  return Category.fromMap(rows.single);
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

  tearDownAll(() => DatabaseHelper.resetForTesting(deleteFile: true));

  group('money helpers', () {
    test('every cent value round-trips exactly', () {
      for (var cents = 0; cents <= 500000; cents++) {
        expect(toMinor(fromMinor(cents)), cents);
      }
    });

    test('rounds half away from zero and handles negatives', () {
      expect(toMinor(19.99), 1999);
      expect(toMinor(-19.99), -1999);
      expect(toMinor(0.005), 1);
      expect(fromMinor(-250), -2.5);
    });

    test('sumMoney is exact where a double fold drifts', () {
      final tenths = List<double>.filled(10, 0.1);
      expect(tenths.fold<double>(0, (a, b) => a + b), isNot(1.0));
      expect(sumMoney(tenths), 1.0);
      expect(sumMoney(List<double>.filled(1000, 0.1)), 100.0);
      expect(sumMoney(const []), 0.0);
    });
  });

  group('storage', () {
    test('amounts and balances are stored as integer minor units', () async {
      final repo = ExpenseRepository();
      await AccountRepository().updateBalance('cash', 100.10);
      await repo.addExpense(
        amount: 19.99,
        category: await _food(),
        accountId: 'cash',
        date: DateTime(2025, 6, 1),
      );

      final db = await DatabaseHelper.instance.database;
      final expense = (await db.query('expenses')).single['amount'];
      final balance = (await db.query('accounts')).single['balance'];
      expect(expense, isA<int>());
      expect(expense, 1999);
      expect(balance, isA<int>());
      expect(balance, 8011); // 100.10 - 19.99

      expect((await repo.getAllExpenses()).single.amount, 19.99);
      expect(
        (await AccountRepository().getAccountById('cash'))!.balance,
        80.11,
      );
    });

    test('new databases declare money columns as INTEGER', () async {
      final db = await DatabaseHelper.instance.database;
      for (final entry in DatabaseHelper.moneyColumns.entries) {
        final info = await db.rawQuery('PRAGMA table_info(${entry.key})');
        for (final column in entry.value) {
          final type = info.firstWhere((c) => c['name'] == column)['type'];
          expect(type, 'INTEGER', reason: '${entry.key}.$column');
        }
      }
    });

    test('budget limits round-trip and tiny limits count as unset', () async {
      final repo = BudgetRepository();
      await repo.upsertLimit(
        categoryId: 'food',
        year: 2025,
        month: 6,
        limitAmount: 150.25,
      );
      await repo.upsertLimit(
        categoryId: 'rent',
        year: 2025,
        month: 6,
        limitAmount: 0.004,
      );
      expect(await repo.limitsForMonth(2025, 6), {'food': 150.25});
    });
  });

  group('exact totals', () {
    test('expense totals add up without drift', () async {
      final repo = ExpenseRepository();
      final food = await _food();
      await AccountRepository().updateBalance('cash', 100);
      for (final amount in [0.1, 0.2, 0.1, 0.2, 0.1]) {
        await repo.addExpense(
          amount: amount,
          category: food,
          accountId: 'cash',
          date: DateTime(2025, 3, 5),
        );
      }
      expect((await repo.getMonthlyTotalsForYear(2025))[3], 0.7);
      final range = await repo.getTotalExpenses(
        DateTime(2025, 3, 1),
        DateTime(2025, 3, 31),
      );
      expect(range, 0.7);
      final byCategory = await repo.getExpensesByCategories(
        DateTime(2025, 3, 1),
        DateTime(2025, 3, 31),
      );
      expect(byCategory[food], 0.7);
      // 100 - 0.7, not 99.30000000000001
      expect((await AccountRepository().getAccountById('cash'))!.balance, 99.3);
    });

    test('income totals and total balance are exact', () async {
      final repo = IncomeRepository();
      for (final amount in [0.1, 0.2]) {
        await repo.addIncome(
          Income(
            id: 'i$amount',
            amount: amount,
            category: 'Salary',
            accountId: 'cash',
            date: DateTime(2025, 4, 2),
            createdAt: DateTime(2025, 4, 2),
          ),
        );
      }
      expect((await repo.getMonthlyTotalsForYear(2025))[4], 0.3);
      expect(await AccountRepository().getTotalBalance(), 0.3);
    });

    test('settling in thirds completes a 0.3 IOU exactly', () async {
      await AccountRepository().updateBalance('cash', 10);
      final repo = UdharRepository();
      final udhar = await repo.addUdhar(
        personName: 'Sam',
        type: UdharType.dena,
        amount: 0.3,
        accountId: 'cash',
        date: DateTime(2025, 5, 1),
      );
      for (var i = 0; i < 3; i++) {
        await repo.addSettlement(
          udharId: udhar.id,
          amount: 0.1,
          accountId: 'cash',
          date: DateTime(2025, 5, 2),
        );
      }
      final done = (await repo.getUdharById(udhar.id))!;
      expect(done.status, UdharStatus.completed);
      expect(done.paidAmount, 0.3);
      expect(done.pendingAmount, 0.0);
      await expectLater(
        repo.addSettlement(
          udharId: udhar.id,
          amount: 0.01,
          accountId: 'cash',
          date: DateTime(2025, 5, 3),
        ),
        throwsStateError,
      );
    });
  });

  group('search', () {
    test('finds an amount by its decimal text, not minor units', () async {
      final repo = ExpenseRepository();
      await AccountRepository().updateBalance('cash', 500);
      await repo.addExpense(
        amount: 49.5,
        category: await _food(),
        accountId: 'cash',
        date: DateTime(2025, 6, 1),
      );
      Future<int> hits(String q) async => (await repo.getExpensesFiltered(
        ExpenseFilters(searchQuery: q),
      )).length;
      expect(await hits('49.5'), 1);
      expect(await hits('49.50'), 1);
      expect(await hits('4950'), 0);
    });
  });

  group('backup', () {
    test(
      'export is schema 3 with integer amounts and restores exactly',
      () async {
        final backup = BackupService(DatabaseHelper.instance);
        await AccountRepository().updateBalance('cash', 12.34);
        final payload = await backup.buildBackupPayload();
        expect(payload['schemaVersion'], 3);
        expect((payload['accounts'] as List).first['balance'], 1234);

        await AccountRepository().updateBalance('cash', 0);
        await backup.importReplaceAll(payload);
        expect(
          (await AccountRepository().getAccountById('cash'))!.balance,
          12.34,
        );
      },
    );

    test(
      'a decimal backup from before schema 3 is converted on import',
      () async {
        final backup = BackupService(DatabaseHelper.instance);
        final payload = await backup.buildBackupPayload();
        payload['schemaVersion'] = 2;
        payload['accounts'] = [
          {
            'id': 'cash',
            'name': 'Cash',
            'type': 'cash',
            'balance': 250.5,
            'createdAt': 'x',
            'updatedAt': 'x',
          },
        ];
        payload['expenses'] = [
          {
            'id': 'e1',
            'amount': 19.99,
            'category': 'food',
            'accountId': 'cash',
            'date': DateTime(2025, 1, 1).toIso8601String(),
            'createdAt': 'x',
          },
        ];

        await backup.importReplaceAll(payload);

        final db = await DatabaseHelper.instance.database;
        expect((await db.query('accounts')).single['balance'], 25050);
        expect((await db.query('expenses')).single['amount'], 1999);
      },
    );

    test(
      'a current backup with a fractional or bad amount is rejected',
      () async {
        final backup = BackupService(DatabaseHelper.instance);
        for (final bad in <Object?>[12.5, 'ten', double.nan]) {
          final payload = await backup.buildBackupPayload();
          payload['accounts'] = [
            {
              'id': 'cash',
              'name': 'Cash',
              'type': 'cash',
              'balance': bad,
              'createdAt': 'x',
              'updatedAt': 'x',
            },
          ];
          await expectLater(
            backup.importReplaceAll(payload),
            throwsA(isA<BackupFormatException>()),
            reason: '$bad',
          );
        }
        // The failed imports left the existing ledger untouched.
        expect(await AccountRepository().getAccountById('cash'), isNotNull);
      },
    );
  });
}
