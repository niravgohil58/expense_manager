import 'package:expense_app/core/database/database_helper.dart';
import 'package:expense_app/data/models/category_model.dart';
import 'package:expense_app/data/models/income_model.dart';
import 'package:expense_app/data/query/expense_filters.dart';
import 'package:expense_app/data/query/income_filters.dart';
import 'package:expense_app/data/repositories/account_repository.dart';
import 'package:expense_app/data/repositories/expense_repository.dart';
import 'package:expense_app/data/repositories/income_repository.dart';
import 'package:expense_app/presentation/providers/account_provider.dart';
import 'package:expense_app/presentation/providers/expense_provider.dart';
import 'package:expense_app/presentation/providers/income_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Category> _category(String id) async {
  final db = await DatabaseHelper.instance.database;
  final rows = await db.query('categories', where: 'id = ?', whereArgs: [id]);
  return Category.fromMap(rows.single);
}

/// Seeds [count] expenses; every third one shares a timestamp with the
/// previous, and several share an amount, so sort keys tie often.
Future<void> _seedExpenses(int count) async {
  final repo = ExpenseRepository();
  final food = await _category('food');
  final travel = await _category('travel');
  await AccountRepository().updateBalance('cash', 1000000);
  for (var i = 0; i < count; i++) {
    await repo.addExpense(
      amount: (i % 4 + 1).toDouble(),
      category: i.isEven ? food : travel,
      accountId: 'cash',
      date: DateTime(2025, 1, 1 + (i ~/ 3)),
      note: 'n$i',
    );
  }
}

Future<void> _seedIncomes(int count) async {
  final repo = IncomeRepository();
  for (var i = 0; i < count; i++) {
    await repo.addIncome(
      Income(
        id: 'inc$i',
        amount: (i % 3 + 1).toDouble(),
        category: ['Salary', 'bonus', 'Salary', 'Freelance'][i % 4],
        accountId: 'cash',
        date: DateTime(2025, 2, 1 + (i ~/ 2)),
        createdAt: DateTime(2025, 2, 1),
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() => DatabaseHelper.resetForTesting(deleteFile: true));
  tearDownAll(() => DatabaseHelper.resetForTesting(deleteFile: true));

  group('repository paging', () {
    test('pages tile the full result exactly, for every sort', () async {
      await _seedExpenses(23);
      final repo = ExpenseRepository();
      for (final sort in ExpenseSort.values) {
        final filters = ExpenseFilters(sort: sort);
        final all = await repo.getExpensesFiltered(filters);
        expect(all, hasLength(23));

        final paged = <String>[];
        for (var offset = 0; offset < 23; offset += 5) {
          final page = await repo.getExpensesFiltered(
            filters,
            limit: 5,
            offset: offset,
          );
          paged.addAll(page.map((e) => e.id));
        }
        expect(paged, all.map((e) => e.id).toList(), reason: '$sort');
        expect(paged.toSet(), hasLength(23), reason: 'no duplicates: $sort');
      }
    });

    test(
      'paging respects filters and an offset past the end is empty',
      () async {
        await _seedExpenses(12);
        final repo = ExpenseRepository();
        const food = ExpenseFilters(categoryId: 'food');
        final firstPage = await repo.getExpensesFiltered(food, limit: 4);
        expect(firstPage, hasLength(4));
        expect(firstPage.every((e) => e.category.id == 'food'), isTrue);
        expect(
          await repo.getExpensesFiltered(food, limit: 4, offset: 6),
          isEmpty,
        );
      },
    );

    test('income pages tile the full result for every sort', () async {
      await _seedIncomes(17);
      final repo = IncomeRepository();
      for (final sort in IncomeSort.values) {
        final filters = IncomeFilters(sort: sort);
        final all = await repo.getIncomesFiltered(filters);
        final paged = <String>[];
        for (var offset = 0; offset < 17; offset += 4) {
          final page = await repo.getIncomesFiltered(
            filters,
            limit: 4,
            offset: offset,
          );
          paged.addAll(page.map((e) => e.id));
        }
        expect(paged, all.map((e) => e.id).toList(), reason: '$sort');
      }
    });

    test('hasAny and distinct categories come from the database', () async {
      final expenses = ExpenseRepository();
      final incomes = IncomeRepository();
      expect(await expenses.hasAnyExpenses(), isFalse);
      expect(await incomes.hasAnyIncomes(), isFalse);
      expect(await incomes.getDistinctCategories(), isEmpty);

      await _seedExpenses(1);
      await _seedIncomes(8);

      expect(await expenses.hasAnyExpenses(), isTrue);
      expect(await incomes.hasAnyIncomes(), isTrue);
      expect(await incomes.getDistinctCategories(), [
        'bonus',
        'Freelance',
        'Salary',
      ]);
    });
  });

  group('ExpenseProvider paging', () {
    ExpenseProvider newProvider({int pageSize = 5}) =>
        ExpenseProvider(accountProvider: AccountProvider(), pageSize: pageSize);

    test('loads page by page until the end', () async {
      await _seedExpenses(12);
      final p = newProvider();
      expect(p.hasAnyExpenses, isFalse);

      await p.loadExpenses(showLoading: false);
      expect(p.hasAnyExpenses, isTrue);
      expect(p.expensesForList, hasLength(5));
      expect(p.hasMoreExpenses, isTrue);

      await p.loadMoreExpenses();
      expect(p.expensesForList, hasLength(10));
      expect(p.hasMoreExpenses, isTrue);

      await p.loadMoreExpenses();
      expect(p.expensesForList, hasLength(12));
      expect(p.hasMoreExpenses, isFalse);

      await p.loadMoreExpenses(); // nothing left: a no-op
      expect(p.expensesForList, hasLength(12));
      expect(p.expensesForList.map((e) => e.id).toSet(), hasLength(12));
    });

    test(
      'an exact multiple of the page size reports no further page',
      () async {
        await _seedExpenses(10);
        final p = newProvider();
        await p.loadExpenses(showLoading: false);
        await p.loadMoreExpenses();
        expect(p.expensesForList, hasLength(10));
        expect(p.hasMoreExpenses, isFalse);
      },
    );

    test('changing filters restarts from the first page', () async {
      await _seedExpenses(20);
      final p = newProvider();
      await p.loadExpenses(showLoading: false);
      await p.loadMoreExpenses();
      expect(p.expensesForList, hasLength(10));

      await p.setExpenseFilters(const ExpenseFilters(categoryId: 'food'));
      expect(p.expensesForList, hasLength(5));
      expect(p.expensesForList.every((e) => e.category.id == 'food'), isTrue);
      expect(p.hasMoreExpenses, isTrue); // 10 food expenses in total
      // The "has any" flag ignores filters.
      expect(p.hasAnyExpenses, isTrue);

      await p.clearExpenseFilters();
      expect(p.expensesForList, hasLength(5));
    });

    test('a page that finishes after a filter change is discarded', () async {
      await _seedExpenses(20);
      final p = newProvider();
      await p.loadExpenses(showLoading: false);

      final more = p.loadMoreExpenses(); // started with no filter...
      final filtered = p.setExpenseFilters(
        const ExpenseFilters(categoryId: 'travel'),
      ); // ...superseded straight away
      await Future.wait([more, filtered]);

      expect(p.expensesForList, hasLength(5));
      expect(p.expensesForList.every((e) => e.category.id == 'travel'), isTrue);
      expect(p.isLoadingMoreExpenses, isFalse);
    });

    test('refreshing after an add keeps the rows already loaded', () async {
      await _seedExpenses(8);
      final p = newProvider();
      await p.loadExpenses(showLoading: false);
      await p.loadMoreExpenses();
      expect(p.expensesForList, hasLength(8));
      expect(p.hasMoreExpenses, isFalse);

      final ok = await p.addExpense(
        amount: 9,
        category: await _category('food'),
        accountId: 'cash',
        date: DateTime(2030, 1, 1),
      );

      expect(ok, isTrue);
      // The list did not shrink back to one page; the 9th row is behind it.
      expect(p.expensesForList, hasLength(8));
      expect(p.expensesForList.first.amount, 9); // newest first
      expect(p.hasMoreExpenses, isTrue);
    });

    test('deleting a loaded row pulls the next one in', () async {
      await _seedExpenses(8);
      final p = newProvider();
      await p.loadExpenses(showLoading: false);
      await p.loadMoreExpenses();

      final ok = await p.deleteExpense(p.expensesForList.first.id);

      expect(ok, isTrue);
      expect(p.expensesForList, hasLength(7));
      expect(p.hasMoreExpenses, isFalse);
    });
  });

  group('IncomeProvider paging', () {
    IncomeProvider newProvider() =>
        IncomeProvider(accountProvider: AccountProvider(), pageSize: 4);

    test('pages, exposes categories, and restarts on filter change', () async {
      await _seedIncomes(10);
      final p = newProvider();

      await p.loadIncomes(showLoading: false);
      expect(p.hasAnyIncomes, isTrue);
      expect(p.incomesForList, hasLength(4));
      expect(p.hasMoreIncomes, isTrue);
      expect(p.incomeCategories, ['bonus', 'Freelance', 'Salary']);

      await p.loadMoreIncomes();
      await p.loadMoreIncomes();
      expect(p.incomesForList, hasLength(10));
      expect(p.hasMoreIncomes, isFalse);
      expect(p.incomesForList.map((i) => i.id).toSet(), hasLength(10));

      await p.setIncomeFilters(const IncomeFilters(categoryLabel: 'Salary'));
      expect(p.incomesForList.every((i) => i.category == 'Salary'), isTrue);
      // 5 Salary incomes with a page size of 4: one more page is waiting.
      expect(p.incomesForList, hasLength(4));
      expect(p.hasMoreIncomes, isTrue);
      await p.loadMoreIncomes();
      expect(p.incomesForList, hasLength(5));
      expect(p.hasMoreIncomes, isFalse);
    });

    test('a newly used category appears after the next load', () async {
      await _seedIncomes(2);
      final p = newProvider();
      await p.loadIncomes(showLoading: false);
      expect(p.incomeCategories, ['bonus', 'Salary']);

      await p.addIncome(
        amount: 5,
        category: 'Gift',
        accountId: 'cash',
        date: DateTime(2025, 3, 1),
      );

      expect(p.incomeCategories, ['bonus', 'Gift', 'Salary']);
    });
  });
}
