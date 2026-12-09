import 'package:expense_app/core/database/database_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Builds a database as the first released version (schema v1) laid it out.
Future<void> _createV1Database() async {
  await DatabaseHelper.resetForTesting(deleteFile: true);
  final path = (await DatabaseHelper.instance.database).path;
  await DatabaseHelper.resetForTesting(deleteFile: true);

  final db = await openDatabase(
    path,
    version: 1,
    onCreate: (db, _) async {
      await db.execute('''
        CREATE TABLE accounts (
          id TEXT PRIMARY KEY, name TEXT NOT NULL, type TEXT NOT NULL,
          balance REAL NOT NULL DEFAULT 0,
          createdAt TEXT NOT NULL, updatedAt TEXT NOT NULL)''');
      await db.execute('''
        CREATE TABLE expenses (
          id TEXT PRIMARY KEY, amount REAL NOT NULL, category TEXT NOT NULL,
          accountId TEXT NOT NULL, date TEXT NOT NULL, note TEXT,
          createdAt TEXT NOT NULL,
          FOREIGN KEY (accountId) REFERENCES accounts (id))''');
      await db.execute('''
        CREATE TABLE transfers (
          id TEXT PRIMARY KEY, fromAccountId TEXT NOT NULL,
          toAccountId TEXT NOT NULL, amount REAL NOT NULL, date TEXT NOT NULL,
          note TEXT, createdAt TEXT NOT NULL)''');
      await db.execute('''
        CREATE TABLE udhar (
          id TEXT PRIMARY KEY, personName TEXT NOT NULL, type TEXT NOT NULL,
          amount REAL NOT NULL, paidAmount REAL NOT NULL DEFAULT 0,
          accountId TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'pending',
          date TEXT NOT NULL, note TEXT, createdAt TEXT NOT NULL,
          updatedAt TEXT NOT NULL)''');
      await db.execute('''
        CREATE TABLE udhar_settlements (
          id TEXT PRIMARY KEY, udharId TEXT NOT NULL, amount REAL NOT NULL,
          accountId TEXT NOT NULL, date TEXT NOT NULL, note TEXT,
          createdAt TEXT NOT NULL)''');
      final now = DateTime(2024, 1, 1).toIso8601String();
      await db.insert('accounts', {
        'id': 'cash',
        'name': 'Cash',
        'type': 'cash',
        'balance': 250.5,
        'createdAt': now,
        'updatedAt': now,
      });
      // v1 stored the category *name* on expenses.
      await db.insert('expenses', {
        'id': 'e1',
        'amount': 49.5,
        'category': 'Food',
        'accountId': 'cash',
        'date': now,
        'createdAt': now,
      });
    },
  );
  await db.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  tearDownAll(() => DatabaseHelper.resetForTesting(deleteFile: true));

  test(
    'v1 database upgrades to the current schema without losing data',
    () async {
      await _createV1Database();

      final db = await DatabaseHelper.instance.database;
      expect(await db.getVersion(), 7);

      final tables = (await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      )).map((r) => r['name']).toSet();
      expect(
        tables,
        containsAll(<String>[
          'incomes',
          'categories',
          'category_budgets',
          'recurring_templates',
        ]),
      );

      final cols = (await db.rawQuery(
        'PRAGMA table_info(expenses)',
      )).map((r) => r['name']).toSet();
      expect(cols, contains('attachmentPath'));

      // Decimal REAL amounts become integer minor units (cents/paise).
      final balance = (await db.query('accounts')).single['balance'];
      expect(balance, isA<int>());
      expect(balance, 25050);

      // The legacy category name is rewritten to the seeded category id.
      final expense = (await db.query('expenses')).single;
      expect(expense['amount'], 4950);
      expect(expense['category'], 'food');

      expect(await db.query('categories'), hasLength(5));
      final indexes = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index' AND name LIKE 'idx_%'",
      );
      expect(indexes, hasLength(7));

      // The table swap must leave every foreign key pointing at the real
      // table names, with no orphaned rows.
      final fkTargets = (await db.rawQuery(
        'PRAGMA foreign_key_list(expenses)',
      )).map((r) => r['table']).toSet();
      expect(fkTargets, {'accounts', 'categories'});
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect(
        (await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE name LIKE '%_new'",
        )),
        isEmpty,
      );

      // Foreign keys stay enforced after the upgrade.
      expect(
        () => db.insert('incomes', {
          'id': 'bad',
          'amount': 1,
          'category': 'x',
          'accountId': 'missing',
          'date': 'd',
          'createdAt': 'd',
        }),
        throwsA(isA<DatabaseException>()),
      );
    },
  );
}
