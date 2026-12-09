import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/database/database_helper.dart';
import '../../core/money/money.dart';

/// Escapes CSV cells with commas, quotes, and prevents formula injection (CWE-1236).
String csvEscape(String value) {
  var s = value.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
  if (s.isNotEmpty &&
      (s.startsWith('=') ||
          s.startsWith('+') ||
          s.startsWith('-') ||
          s.startsWith('@'))) {
    s = "'$s";
  }
  if (s.contains(',') || s.contains('"')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

/// Writes readable CSV files next to JSON backups (documents dir).
class CsvExportService {
  CsvExportService(this._db);

  final DatabaseHelper _db;

  /// Money columns are stored as minor units; the CSV shows readable decimals.
  static String _cell(String table, String column, Object? value) {
    if (value == null) return '';
    final isMoney =
        DatabaseHelper.moneyColumns[table]?.contains(column) ?? false;
    if (isMoney && value is num) return fromMinor(value).toStringAsFixed(2);
    return '$value';
  }

  /// The CSV is for people, so show the category name rather than its id.
  /// An id with no matching category (deleted) is kept as-is.
  @visibleForTesting
  static List<Map<String, dynamic>> withCategoryNames(
    List<Map<String, dynamic>> rows,
    Map<String, String> names,
  ) => [
    for (final row in rows)
      {...row, 'category': names[row['category']] ?? row['category']},
  ];

  Future<String> _writeCsv({
    required String filePrefix,
    required String table,
    required List<String> headers,
    required List<Map<String, dynamic>> rows,
  }) async {
    final docs = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().toIso8601String().replaceAll(
      RegExp(r'[:.]'),
      '-',
    );
    final path = p.join(docs.path, '${filePrefix}_$stamp.csv');
    final sb = StringBuffer();
    sb.writeln(headers.map(csvEscape).join(','));
    for (final row in rows) {
      sb.writeln(
        headers.map((h) => csvEscape(_cell(table, h, row[h]))).join(','),
      );
    }
    await File(path).writeAsString(sb.toString());
    return path;
  }

  /// Returns paths for accounts, expenses, incomes CSV files.
  Future<(String, String, String)> exportToDocumentsFiles() async {
    final db = await _db.database;
    final accounts = await db.query('accounts');
    final categoryNames = {
      for (final c in await db.query('categories'))
        c['id'] as String: c['name'] as String,
    };
    final expenses = withCategoryNames(
      await db.query('expenses'),
      categoryNames,
    );
    final incomes = withCategoryNames(await db.query('incomes'), categoryNames);

    final accountsPath = await _writeCsv(
      filePrefix: 'expense_manager_accounts',
      table: 'accounts',
      headers: ['id', 'name', 'type', 'balance', 'createdAt', 'updatedAt'],
      rows: accounts,
    );

    final expensesPath = await _writeCsv(
      filePrefix: 'expense_manager_expenses',
      table: 'expenses',
      headers: [
        'id',
        'amount',
        'category',
        'accountId',
        'date',
        'note',
        'createdAt',
      ],
      rows: expenses,
    );

    final incomesPath = await _writeCsv(
      filePrefix: 'expense_manager_incomes',
      table: 'incomes',
      headers: [
        'id',
        'amount',
        'category',
        'accountId',
        'date',
        'note',
        'createdAt',
      ],
      rows: incomes,
    );

    return (accountsPath, expensesPath, incomesPath);
  }
}
