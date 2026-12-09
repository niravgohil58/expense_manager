import 'package:sqflite/sqflite.dart';

import '../../core/database/database_helper.dart';
import '../../core/money/money.dart';
import '../models/income_model.dart';
import '../query/date_bounds.dart';
import '../query/income_filters.dart';
import 'account_repository.dart';

/// Repository for Income operations
class IncomeRepository {
  final DatabaseHelper _databaseHelper;
  final AccountRepository _accountRepository;

  static const String _incomeTable = 'incomes';

  IncomeRepository({
    DatabaseHelper? databaseHelper,
    AccountRepository? accountRepository,
  })  : _databaseHelper = databaseHelper ?? DatabaseHelper.instance,
        _accountRepository = accountRepository ??
            AccountRepository(dbHelper: databaseHelper ?? DatabaseHelper.instance);

  /// Get all incomes
  Future<List<Income>> getAllIncomes() async {
    final result = await _databaseHelper.queryAll(_incomeTable);
    return result.map((map) => Income.fromMap(map)).toList();
  }

  static String _orderByClause(IncomeSort sort) {
    switch (sort) {
      case IncomeSort.dateNewestFirst:
        return 'date DESC';
      case IncomeSort.dateOldestFirst:
        return 'date ASC';
      case IncomeSort.amountHighFirst:
        return 'amount DESC, date DESC';
      case IncomeSort.amountLowFirst:
        return 'amount ASC, date DESC';
    }
  }

  /// Whether at least one income exists, ignoring any list filters.
  Future<bool> hasAnyIncomes() async {
    final db = await _databaseHelper.database;
    final rows = await db.rawQuery(
      'SELECT EXISTS(SELECT 1 FROM $_incomeTable) AS present',
    );
    return rows.first['present'] == 1;
  }

  /// Distinct category labels used by any income, case-insensitively sorted.
  Future<List<String>> getDistinctCategories() async {
    final db = await _databaseHelper.database;
    final rows = await db.rawQuery(
      'SELECT DISTINCT category FROM $_incomeTable '
      'ORDER BY category COLLATE NOCASE',
    );
    return [for (final row in rows) row['category'] as String];
  }

  /// Incomes matching [filters] (search, dates, category label, account, sort).
  ///
  /// With [limit] only that many rows are returned, starting at [offset].
  /// Ties in the sort key are broken by id, so pages never overlap or skip.
  Future<List<Income>> getIncomesFiltered(
    IncomeFilters filters, {
    int? limit,
    int offset = 0,
  }) async {
    final db = await _databaseHelper.database;

    final buffer = StringBuffer('''
      SELECT * FROM $_incomeTable
      WHERE 1 = 1
    ''');

    final args = <Object?>[];

    if (filters.startDate != null) {
      buffer.write(' AND date >= ?');
      args.add(filters.startDate!.toIso8601String());
    }
    if (filters.endDate != null) {
      buffer.write(' AND date < ?');
      args.add(exclusiveEnd(filters.endDate!).toIso8601String());
    }
    if (filters.accountId != null) {
      buffer.write(' AND accountId = ?');
      args.add(filters.accountId);
    }
    final cat = filters.categoryLabel?.trim();
    if (cat != null && cat.isNotEmpty) {
      buffer.write(' AND category = ?');
      args.add(cat);
    }

    final q = filters.searchQuery?.trim();
    if (q != null && q.isNotEmpty) {
      final pattern = '%$q%';
      buffer.write(
        ' AND (IFNULL(note, \'\') LIKE ? OR IFNULL(category, \'\') LIKE ? OR printf(\'%.2f\', amount / 100.0) LIKE ?)',
      );
      args.add(pattern);
      args.add(pattern);
      args.add(pattern);
    }

    buffer.write(' ORDER BY ${_orderByClause(filters.sort)}, id');
    if (limit != null) {
      buffer.write(' LIMIT ? OFFSET ?');
      args
        ..add(limit)
        ..add(offset);
    }

    final results = await db.rawQuery(buffer.toString(), args);
    return results.map((map) => Income.fromMap(map)).toList();
  }

  /// Get incomes by date range
  Future<List<Income>> getIncomesByDateRange(DateTime start, DateTime end) async {
    final result = await _databaseHelper.queryWhere(
      _incomeTable,
      'date >= ? AND date < ?',
      [start.toIso8601String(), exclusiveEnd(end).toIso8601String()],
    );
    final incomes = result.map((map) => Income.fromMap(map)).toList();
    incomes.sort((a, b) => b.date.compareTo(a.date));
    return incomes;
  }

  /// Total income in the date range, summed by the database.
  Future<double> getTotalIncome(DateTime start, DateTime end) async {
    final db = await _databaseHelper.database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM $_incomeTable '
      'WHERE date >= ? AND date < ?',
      [start.toIso8601String(), exclusiveEnd(end).toIso8601String()],
    );
    return fromMinor(rows.first['total'] as num);
  }

  /// Returns a map of month (1..12) -> total incomes for [year] via a single aggregate query.
  Future<Map<int, double>> getMonthlyTotalsForYear(int year) async {
    final db = await _databaseHelper.database;
    final start = DateTime(year, 1, 1).toIso8601String();
    final end = DateTime(year + 1, 1, 1).toIso8601String();
    final results = await db.rawQuery('''
      SELECT 
        CAST(strftime('%m', date) AS INTEGER) AS m,
        SUM(amount) AS total
      FROM $_incomeTable
      WHERE date >= ? AND date < ?
      GROUP BY m
    ''', [start, end]);

    final map = <int, double>{};
    for (final row in results) {
      final m = row['m'];
      final total = row['total'];
      if (m is int && total is num) {
        map[m] = fromMinor(total);
      }
    }
    return map;
  }

  /// Insert income and credit account in one transaction.
  Future<void> addIncome(Income income) async {
    await _databaseHelper.transaction((txn) async {
      await txn.insert(_incomeTable, income.toMap());
      await _accountRepository.applyBalanceDeltaTxn(txn, income.accountId, income.amount);
    });
  }

  /// Reads the stored row for [id] inside [txn]; the in-memory list may be stale.
  Future<Income> _storedIncome(Transaction txn, String id) async {
    final rows = await txn.query(
      _incomeTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('Income not found: $id');
    return Income.fromMap(rows.first);
  }

  /// Reverts the stored income, applies [updated], and persists the row.
  ///
  /// The reversal may take the balance below zero when the income was already
  /// spent; correcting a record must always be possible.
  Future<void> updateIncomeWithLedger(Income updated) async {
    await _databaseHelper.transaction((txn) async {
      final original = await _storedIncome(txn, updated.id);
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        original.accountId,
        -original.amount,
        allowNegative: true,
      );
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        updated.accountId,
        updated.amount,
      );
      await txn.update(
        _incomeTable,
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );
    });
  }

  /// Deletes the income and removes its credit from the account balance.
  ///
  /// The balance may go negative if the income was already spent.
  Future<void> deleteIncomeWithLedger(String id) async {
    await _databaseHelper.transaction((txn) async {
      final income = await _storedIncome(txn, id);
      await txn.delete(
        _incomeTable,
        where: 'id = ?',
        whereArgs: [id],
      );
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        income.accountId,
        -income.amount,
        allowNegative: true,
      );
    });
  }
}
