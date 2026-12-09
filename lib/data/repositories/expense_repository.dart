import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/database_helper.dart';
import '../../core/money/money.dart';
import '../models/category_model.dart';
import '../models/expense_model.dart';
import '../models/transfer_model.dart';
import '../query/date_bounds.dart';
import '../query/expense_filters.dart';
import 'account_repository.dart';

/// Repository for Expense and Transfer database operations
class ExpenseRepository {
  final DatabaseHelper _dbHelper;
  final Uuid _uuid;
  final AccountRepository _accountRepository;

  ExpenseRepository({
    DatabaseHelper? dbHelper,
    Uuid? uuid,
    AccountRepository? accountRepository,
  }) : _dbHelper = dbHelper ?? DatabaseHelper.instance,
       _uuid = uuid ?? const Uuid(),
       _accountRepository =
           accountRepository ??
           AccountRepository(dbHelper: dbHelper ?? DatabaseHelper.instance);

  static const String _expenseTable = 'expenses';
  static const String _transferTable = 'transfers';

  Future<void> _deleteReceiptIfExists(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (e) {
      // A leftover image only wastes space; the ledger change already succeeded.
      debugPrint('[ExpenseRepository] could not delete receipt $path: $e');
    }
  }

  // ============ EXPENSE OPERATIONS ============

  /// Add new expense and deduct from account in one transaction.
  Future<Expense> addExpense({
    required double amount,
    required Category category,
    required String accountId,
    required DateTime date,
    String? note,
    String? attachmentPath,
  }) async {
    final expense = Expense(
      id: _uuid.v4(),
      amount: amount,
      category: category,
      accountId: accountId,
      date: date,
      note: note,
      createdAt: DateTime.now(),
      attachmentPath: attachmentPath,
    );
    await _dbHelper.transaction((txn) async {
      await txn.insert(_expenseTable, expense.toMap());
      await _accountRepository.applyBalanceDeltaTxn(txn, accountId, -amount);
    });
    return expense;
  }

  /// Get all expenses
  Future<List<Expense>> getAllExpenses() async {
    final db = await _dbHelper.database;
    final results = await db.rawQuery('''
      SELECT 
        e.*,
        c.id as categoryId,
        c.name as categoryName,
        c.iconCode as categoryIconCode,
        c.colorValue as categoryColorValue,
        c.isEnabled as categoryIsEnabled,
        c.isSystem as categoryIsSystem
      FROM $_expenseTable e
      LEFT JOIN categories c ON e.category = c.id
      ORDER BY e.date DESC
    ''');

    return results.map((map) => Expense.fromMap(map)).toList();
  }

  static String _orderByClause(ExpenseSort sort) {
    switch (sort) {
      case ExpenseSort.dateNewestFirst:
        return 'e.date DESC';
      case ExpenseSort.dateOldestFirst:
        return 'e.date ASC';
      case ExpenseSort.amountHighFirst:
        return 'e.amount DESC, e.date DESC';
      case ExpenseSort.amountLowFirst:
        return 'e.amount ASC, e.date DESC';
    }
  }

  /// Whether at least one expense exists, ignoring any list filters.
  Future<bool> hasAnyExpenses() async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      'SELECT EXISTS(SELECT 1 FROM $_expenseTable) AS present',
    );
    return rows.first['present'] == 1;
  }

  /// Expenses matching [filters] (search, dates, category, account, sort).
  ///
  /// With [limit] only that many rows are returned, starting at [offset].
  /// Ties in the sort key are broken by id, so pages never overlap or skip.
  Future<List<Expense>> getExpensesFiltered(
    ExpenseFilters filters, {
    int? limit,
    int offset = 0,
  }) async {
    final db = await _dbHelper.database;

    final buffer = StringBuffer('''
      SELECT 
        e.*,
        c.id as categoryId,
        c.name as categoryName,
        c.iconCode as categoryIconCode,
        c.colorValue as categoryColorValue,
        c.isEnabled as categoryIsEnabled,
        c.isSystem as categoryIsSystem
      FROM $_expenseTable e
      LEFT JOIN categories c ON e.category = c.id
      WHERE 1 = 1
    ''');

    final args = <Object?>[];

    if (filters.startDate != null) {
      buffer.write(' AND e.date >= ?');
      args.add(filters.startDate!.toIso8601String());
    }
    if (filters.endDate != null) {
      buffer.write(' AND e.date < ?');
      args.add(exclusiveEnd(filters.endDate!).toIso8601String());
    }
    if (filters.categoryId != null) {
      buffer.write(' AND e.category = ?');
      args.add(filters.categoryId);
    }
    if (filters.accountId != null) {
      buffer.write(' AND e.accountId = ?');
      args.add(filters.accountId);
    }

    final q = filters.searchQuery?.trim();
    if (q != null && q.isNotEmpty) {
      final pattern = '%$q%';
      buffer.write(
        ' AND (IFNULL(e.note, \'\') LIKE ? OR IFNULL(c.name, \'\') LIKE ? OR printf(\'%.2f\', e.amount / 100.0) LIKE ?)',
      );
      args.add(pattern);
      args.add(pattern);
      args.add(pattern);
    }

    buffer.write(' ORDER BY ${_orderByClause(filters.sort)}, e.id');
    if (limit != null) {
      buffer.write(' LIMIT ? OFFSET ?');
      args
        ..add(limit)
        ..add(offset);
    }

    final results = await db.rawQuery(buffer.toString(), args);
    return results.map((map) => Expense.fromMap(map)).toList();
  }

  /// Get expense by id
  Future<Expense?> getExpenseById(String id) async {
    final db = await _dbHelper.database;
    final results = await db.rawQuery(
      '''
      SELECT 
        e.*,
        c.id as categoryId,
        c.name as categoryName,
        c.iconCode as categoryIconCode,
        c.colorValue as categoryColorValue,
        c.isEnabled as categoryIsEnabled,
        c.isSystem as categoryIsSystem
      FROM $_expenseTable e
      LEFT JOIN categories c ON e.category = c.id
      WHERE e.id = ?
    ''',
      [id],
    );

    return results.isNotEmpty ? Expense.fromMap(results.first) : null;
  }

  /// Get expenses by date range
  Future<List<Expense>> getExpensesByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _dbHelper.database;
    final results = await db.rawQuery(
      '''
      SELECT 
        e.*,
        c.id as categoryId,
        c.name as categoryName,
        c.iconCode as categoryIconCode,
        c.colorValue as categoryColorValue,
        c.isEnabled as categoryIsEnabled,
        c.isSystem as categoryIsSystem
      FROM $_expenseTable e
      LEFT JOIN categories c ON e.category = c.id
      WHERE e.date >= ? AND e.date < ?
      ORDER BY e.date DESC
    ''',
      [start.toIso8601String(), exclusiveEnd(end).toIso8601String()],
    );

    return results.map((map) => Expense.fromMap(map)).toList();
  }

  /// Get expenses by category
  Future<List<Expense>> getExpensesByCategory(Category category) async {
    final db = await _dbHelper.database;
    final results = await db.rawQuery(
      '''
      SELECT 
        e.*,
        c.id as categoryId,
        c.name as categoryName,
        c.iconCode as categoryIconCode,
        c.colorValue as categoryColorValue,
        c.isEnabled as categoryIsEnabled,
        c.isSystem as categoryIsSystem
      FROM $_expenseTable e
      LEFT JOIN categories c ON e.category = c.id
      WHERE e.category = ?
      ORDER BY e.date DESC
    ''',
      [category.id],
    );

    return results.map((map) => Expense.fromMap(map)).toList();
  }

  /// Get expenses for a specific month
  Future<List<Expense>> getExpensesForMonth(int year, int month) async {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0, 23, 59, 59);
    return getExpensesByDateRange(start, end);
  }

  /// Returns a map of month (1..12) -> total expenses for [year] via a single aggregate query.
  Future<Map<int, double>> getMonthlyTotalsForYear(int year) async {
    final db = await _dbHelper.database;
    final start = DateTime(year, 1, 1).toIso8601String();
    final end = DateTime(year + 1, 1, 1).toIso8601String();
    final results = await db.rawQuery(
      '''
      SELECT 
        CAST(strftime('%m', date) AS INTEGER) AS m,
        SUM(amount) AS total
      FROM $_expenseTable
      WHERE date >= ? AND date < ?
      GROUP BY m
    ''',
      [start, end],
    );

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

  /// Total expenses in the date range, summed by the database.
  Future<double> getTotalExpenses(DateTime start, DateTime end) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM $_expenseTable '
      'WHERE date >= ? AND date < ?',
      [start.toIso8601String(), exclusiveEnd(end).toIso8601String()],
    );
    return fromMinor(rows.first['total'] as num);
  }

  /// Total spent per category id in the date range (categories with no
  /// expenses are absent), summed by the database.
  Future<Map<String, double>> getCategoryTotals(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      'SELECT category, SUM(amount) AS total FROM $_expenseTable '
      'WHERE date >= ? AND date < ? GROUP BY category',
      [start.toIso8601String(), exclusiveEnd(end).toIso8601String()],
    );
    return {
      for (final row in rows)
        row['category'] as String: fromMinor(row['total'] as num),
    };
  }

  /// Total spent in one category in the date range.
  Future<double> getTotalForCategory(
    String categoryId,
    DateTime start,
    DateTime end,
  ) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM $_expenseTable '
      'WHERE category = ? AND date >= ? AND date < ?',
      [
        categoryId,
        start.toIso8601String(),
        exclusiveEnd(end).toIso8601String(),
      ],
    );
    return fromMinor(rows.first['total'] as num);
  }

  /// Spending per category for the date range, largest first.
  ///
  /// Grouped and summed by the database; only one row per category comes
  /// back. Rows whose category was deleted are merged under one "Unknown"
  /// category.
  Future<Map<Category, double>> getExpensesByCategories(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        c.id as categoryId,
        c.name as categoryName,
        c.iconCode as categoryIconCode,
        c.colorValue as categoryColorValue,
        c.isEnabled as categoryIsEnabled,
        c.isSystem as categoryIsSystem,
        SUM(e.amount) AS total
      FROM $_expenseTable e
      LEFT JOIN categories c ON e.category = c.id
      WHERE e.date >= ? AND e.date < ?
      GROUP BY e.category
    ''',
      [start.toIso8601String(), exclusiveEnd(end).toIso8601String()],
    );

    // Orphaned rows share one placeholder category, so merge them in minor
    // units; Category equality is by id.
    final minorTotals = <Category, int>{};
    for (final row in rows) {
      minorTotals.update(
        Category.fromJoinedRow(row),
        (total) => total + (row['total'] as num).round(),
        ifAbsent: () => (row['total'] as num).round(),
      );
    }
    // Sorted after merging, because merging can change the order.
    final sorted = minorTotals.entries.toList()
      ..sort((a, b) {
        final byTotal = b.value.compareTo(a.value);
        return byTotal != 0 ? byTotal : a.key.name.compareTo(b.key.name);
      });
    return {for (final e in sorted) e.key: fromMinor(e.value)};
  }

  /// Reads the stored row for [id] inside [txn]; the in-memory list may be stale.
  Future<Map<String, Object?>> _storedExpense(
    Transaction txn,
    String id,
  ) async {
    final rows = await txn.query(
      _expenseTable,
      columns: ['amount', 'accountId', 'attachmentPath'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('Expense not found: $id');
    return rows.first;
  }

  /// Reverts the stored expense, applies [updated], and persists the row.
  Future<void> updateExpenseWithLedger(Expense updated) async {
    String? oldAttachment;
    await _dbHelper.transaction((txn) async {
      final stored = await _storedExpense(txn, updated.id);
      oldAttachment = stored['attachmentPath'] as String?;
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        stored['accountId'] as String,
        fromMinor(stored['amount'] as num),
      );
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        updated.accountId,
        -updated.amount,
      );
      await txn.update(
        _expenseTable,
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );
    });
    if (oldAttachment != updated.attachmentPath) {
      await _deleteReceiptIfExists(oldAttachment);
    }
  }

  /// Deletes the expense and credits its amount back in one transaction.
  Future<void> deleteExpenseWithLedger(String id) async {
    String? attachment;
    await _dbHelper.transaction((txn) async {
      final stored = await _storedExpense(txn, id);
      attachment = stored['attachmentPath'] as String?;
      await txn.delete(_expenseTable, where: 'id = ?', whereArgs: [id]);
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        stored['accountId'] as String,
        fromMinor(stored['amount'] as num),
      );
    });
    await _deleteReceiptIfExists(attachment);
  }

  // ============ TRANSFER OPERATIONS ============

  /// Insert transfer and update both account balances atomically.
  Future<Transfer> addTransfer({
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    required DateTime date,
    String? note,
  }) async {
    final transfer = Transfer(
      id: _uuid.v4(),
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      amount: amount,
      date: date,
      note: note,
      createdAt: DateTime.now(),
    );
    await _dbHelper.transaction((txn) async {
      await txn.insert(_transferTable, transfer.toMap());
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        fromAccountId,
        -amount,
      );
      await _accountRepository.applyBalanceDeltaTxn(txn, toAccountId, amount);
    });
    return transfer;
  }

  /// Get all transfers
  Future<List<Transfer>> getAllTransfers() async {
    final maps = await _dbHelper.queryAll(_transferTable);
    return maps.map((map) => Transfer.fromMap(map)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get transfer by id
  Future<Transfer?> getTransferById(String id) async {
    final map = await _dbHelper.queryById(_transferTable, id);
    return map != null ? Transfer.fromMap(map) : null;
  }

  /// Delete transfer and revert account balances atomically.
  ///
  /// The receiving account may go negative if the money was already spent:
  /// undoing a record must always be possible.
  Future<void> deleteTransfer(String id) async {
    await _dbHelper.transaction((txn) async {
      final rows = await txn.query(
        _transferTable,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final transfer = Transfer.fromMap(rows.first);
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        transfer.fromAccountId,
        transfer.amount,
      );
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        transfer.toAccountId,
        -transfer.amount,
        allowNegative: true,
      );
      await txn.delete(_transferTable, where: 'id = ?', whereArgs: [id]);
    });
  }
}
