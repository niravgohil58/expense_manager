import 'dart:async';

import 'package:expense_app/core/database/database_helper.dart';
import 'package:expense_app/core/money/money.dart';
import 'package:expense_app/data/models/category_model.dart';
import 'package:expense_app/data/models/income_model.dart';
import 'package:expense_app/data/models/udhar_model.dart';
import 'package:expense_app/data/repositories/account_repository.dart';
import 'package:expense_app/data/repositories/expense_repository.dart';
import 'package:expense_app/data/repositories/income_repository.dart';
import 'package:expense_app/data/repositories/udhar_repository.dart';
import 'package:expense_app/presentation/providers/account_provider.dart';
import 'package:expense_app/presentation/providers/expense_provider.dart';
import 'package:expense_app/presentation/providers/income_provider.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Category> _category(String id) async {
  final db = await DatabaseHelper.instance.database;
  final rows = await db.query('categories', where: 'id = ?', whereArgs: [id]);
  return Category.fromMap(rows.single);
}

/// Waits until [notifier] reports a change (or fails after a timeout).
Future<void> _nextNotification(ChangeNotifier notifier) {
  final done = Completer<void>();
  void listener() {
    if (!done.isCompleted) done.complete();
  }

  notifier.addListener(listener);
  return done.future
      .timeout(const Duration(seconds: 5))
      .whenComplete(() => notifier.removeListener(listener));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() => DatabaseHelper.resetForTesting(deleteFile: true));
  tearDownAll(() => DatabaseHelper.resetForTesting(deleteFile: true));

  group('expense aggregates match a Dart reference', () {
    final from = DateTime(2025, 1, 1);
    final to = DateTime(2025, 12, 31, 23, 59, 59);

    Future<void> seed() async {
      final repo = ExpenseRepository();
      final food = await _category('food');
      final travel = await _category('travel');
      final rent = await _category('rent');
      await AccountRepository().updateBalance('cash', 1000000);

      // 60 expenses across 2024-2026, three categories, awkward cents.
      for (var i = 0; i < 60; i++) {
        final category = [food, travel, rent][i % 3];
        await repo.addExpense(
          amount: 0.1 * (i % 7 + 1) + i * 1.07,
          category: category,
          accountId: 'cash',
          date: DateTime(2024, 11 + i % 27 ~/ 2, 1 + i % 27, i % 24, i % 60),
        );
      }
      // Range boundaries: first instant, and the last second with a fraction.
      await repo.addExpense(
        amount: 5.05,
        category: food,
        accountId: 'cash',
        date: from,
      );
      await repo.addExpense(
        amount: 7.07,
        category: food,
        accountId: 'cash',
        date: DateTime(2025, 12, 31, 23, 59, 59, 500),
      );
      await repo.addExpense(
        amount: 9.09,
        category: food,
        accountId: 'cash',
        date: DateTime(2026, 1, 1),
      );
    }

    test('total, per-category and per-id totals', () async {
      await seed();
      final repo = ExpenseRepository();
      final rows = await repo.getExpensesByDateRange(from, to);
      expect(rows.length, greaterThan(20));

      // Reference: plain Dart over the loaded rows, in minor units.
      final refTotal = rows.fold<int>(0, (t, e) => t + toMinor(e.amount));
      final refByCategory = <String, int>{};
      for (final e in rows) {
        refByCategory.update(
          e.category.id,
          (t) => t + toMinor(e.amount),
          ifAbsent: () => toMinor(e.amount),
        );
      }

      expect(await repo.getTotalExpenses(from, to), fromMinor(refTotal));

      final totals = await repo.getCategoryTotals(from, to);
      expect(totals, {
        for (final e in refByCategory.entries) e.key: fromMinor(e.value),
      });

      final byCategory = await repo.getExpensesByCategories(from, to);
      expect({for (final e in byCategory.entries) e.key.id: e.value}, totals);
      for (final id in refByCategory.keys) {
        expect(
          await repo.getTotalForCategory(id, from, to),
          fromMinor(refByCategory[id]!),
        );
      }
    });

    test('range ends are handled: first instant in, next year out', () async {
      await seed();
      final repo = ExpenseRepository();
      // 5.05 at 2025-01-01 00:00 and 7.07 at 23:59:59.5 on 31 Dec are in;
      // 9.09 on 2026-01-01 is not.
      final day = await repo.getTotalExpenses(
        DateTime(2025, 12, 31),
        DateTime(2025, 12, 31, 23, 59, 59),
      );
      expect(day, 7.07);
      final firstDay = await repo.getTotalForCategory(
        'food',
        DateTime(2025, 1, 1),
        DateTime(2025, 1, 1, 23, 59, 59),
      );
      expect(firstDay, greaterThanOrEqualTo(5.05));
      expect(
        await repo.getTotalExpenses(DateTime(2026, 1, 1), DateTime(2026, 1, 1)),
        9.09,
      );
    });

    test('an empty range gives zero and no categories', () async {
      await seed();
      final repo = ExpenseRepository();
      final start = DateTime(1999, 1, 1);
      final end = DateTime(1999, 1, 31);
      expect(await repo.getTotalExpenses(start, end), 0.0);
      expect(await repo.getCategoryTotals(start, end), isEmpty);
      expect(await repo.getExpensesByCategories(start, end), isEmpty);
      expect(await repo.getTotalForCategory('food', start, end), 0.0);
    });
  });

  test(
    'by-category report orders by total and merges orphaned categories',
    () async {
      final repo = ExpenseRepository();
      await AccountRepository().updateBalance('cash', 1000);
      await repo.addExpense(
        amount: 10,
        category: await _category('food'),
        accountId: 'cash',
        date: DateTime(2025, 5, 1),
      );
      await repo.addExpense(
        amount: 30,
        category: await _category('travel'),
        accountId: 'cash',
        date: DateTime(2025, 5, 2),
      );
      // Two expenses whose categories no longer exist (e.g. an old backup).
      final db = await DatabaseHelper.instance.database;
      await db.execute('PRAGMA foreign_keys = OFF');
      for (final (id, minor) in [('ghost1', 1500), ('ghost2', 2500)]) {
        await db.insert('expenses', {
          'id': id,
          'amount': minor,
          'category': id,
          'accountId': 'cash',
          'date': DateTime(2025, 5, 3).toIso8601String(),
          'createdAt': DateTime(2025, 5, 3).toIso8601String(),
        });
      }
      await db.execute('PRAGMA foreign_keys = ON');

      final report = await repo.getExpensesByCategories(
        DateTime(2025, 5, 1),
        DateTime(2025, 5, 31),
      );

      expect(report.entries.map((e) => (e.key.id, e.value)).toList(), [
        ('unknown', 40.0),
        ('travel', 30.0),
        ('food', 10.0),
      ]);
    },
  );

  test('income, IOU and account totals come from the database', () async {
    final accounts = AccountRepository();
    final incomes = IncomeRepository();
    for (final (i, amount) in [0.1, 0.2, 5.55].indexed) {
      await incomes.addIncome(
        Income(
          id: 'i$i',
          amount: amount,
          category: 'Salary',
          accountId: 'cash',
          date: DateTime(2025, 2, 10 + i),
          createdAt: DateTime(2025, 2, 10),
        ),
      );
    }
    expect(
      await incomes.getTotalIncome(DateTime(2025, 2, 1), DateTime(2025, 2, 28)),
      5.85,
    );
    expect(
      await incomes.getTotalIncome(DateTime(2025, 3, 1), DateTime(2025, 3, 31)),
      0.0,
    );

    final udhar = UdharRepository();
    final lent = await udhar.addUdhar(
      personName: 'A',
      type: UdharType.dena,
      amount: 3,
      accountId: 'cash',
      date: DateTime(2025, 2, 1),
    );
    await udhar.addUdhar(
      personName: 'B',
      type: UdharType.dena,
      amount: 2.5,
      accountId: 'cash',
      date: DateTime(2025, 2, 1),
    );
    await udhar.addUdhar(
      personName: 'C',
      type: UdharType.lena,
      amount: 4.25,
      accountId: 'cash',
      date: DateTime(2025, 2, 1),
    );
    await udhar.addSettlement(
      udharId: lent.id,
      amount: 1.1,
      accountId: 'cash',
      date: DateTime(2025, 2, 2),
    );
    expect(await udhar.getTotalPendingDena(), 4.4); // 1.9 + 2.5
    expect(await udhar.getTotalPendingLena(), 4.25);

    await accounts.addAccount(
      name: 'Bank',
      type: (await accounts.getAllAccounts()).first.type,
      balance: 100.01,
    );
    // cash: 5.85 income - 3 - 2.5 lent + 4.25 borrowed + 1.1 repaid = 5.7
    expect(await accounts.getTotalBalance(), 105.71);
  });

  group('providers cache month totals from SQL', () {
    test('ExpenseProvider loads the month total without being asked', () async {
      final repo = ExpenseRepository();
      await AccountRepository().updateBalance('cash', 1000);
      final now = DateTime.now();
      await repo.addExpense(
        amount: 12.34,
        category: await _category('food'),
        accountId: 'cash',
        date: DateTime(now.year, now.month, 1, 12),
      );
      // An expense in another month must not count.
      await repo.addExpense(
        amount: 99,
        category: await _category('food'),
        accountId: 'cash',
        date: DateTime(now.year, now.month - 1, 15),
      );

      final provider = ExpenseProvider(accountProvider: AccountProvider());
      final refreshed = _nextNotification(provider);
      expect(provider.currentMonthTotal, 0.0); // first read: not loaded yet
      await refreshed;
      expect(provider.currentMonthTotal, 12.34);
    });

    test('adding an expense updates the total', () async {
      await AccountRepository().updateBalance('cash', 1000);
      final provider = ExpenseProvider(accountProvider: AccountProvider());
      await provider.loadExpenses(showLoading: false);
      expect(provider.currentMonthTotal, 0.0);

      final ok = await provider.addExpense(
        amount: 0.1,
        category: await _category('food'),
        accountId: 'cash',
        date: DateTime.now(),
      );
      await provider.addExpense(
        amount: 0.2,
        category: await _category('food'),
        accountId: 'cash',
        date: DateTime.now(),
      );

      expect(ok, isTrue);
      expect(provider.currentMonthTotal, 0.3);
    });

    test('IncomeProvider total and budget-screen category totals', () async {
      final incomes = IncomeProvider(accountProvider: AccountProvider());
      final now = DateTime.now();
      expect(
        await incomes.addIncome(
          amount: 20.5,
          category: 'Salary',
          accountId: 'cash',
          date: DateTime(now.year, now.month, 2),
        ),
        isTrue,
      );
      await incomes.loadIncomes(showLoading: false);
      expect(incomes.currentMonthTotal, 20.5);

      final expenses = ExpenseProvider(accountProvider: AccountProvider());
      await expenses.addExpense(
        amount: 4.5,
        category: await _category('food'),
        accountId: 'cash',
        date: DateTime(now.year, now.month, 3),
      );
      await expenses.addExpense(
        amount: 1.5,
        category: await _category('travel'),
        accountId: 'cash',
        date: DateTime(now.year, now.month, 4),
      );
      expect(await expenses.getCategoryTotalsForMonth(now.year, now.month), {
        'food': 4.5,
        'travel': 1.5,
      });
      expect(
        await expenses.getCategoryTotalsForMonth(now.year - 1, 1),
        isEmpty,
      );
    });
  });
}
