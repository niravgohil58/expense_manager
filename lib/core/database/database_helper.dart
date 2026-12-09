import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../data/query/date_bounds.dart';
import '../money/money.dart';

/// Database helper for SQLite operations
/// Manages all database tables: accounts, expenses, transfers, udhar
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  /// Database file used instead of the default location; set only by tests.
  static String? _pathOverride;

  DatabaseHelper._init();

  static const String _defaultFileName = 'expense_app.db';

  Future<String> _databasePath() async =>
      _pathOverride ?? join(await getDatabasesPath(), _defaultFileName);

  /// Closes the cached connection and clears it; optionally deletes the DB file (tests).
  ///
  /// The first call points this isolate at its own temp file, so test files
  /// running in parallel never share (or delete) one another's database.
  @visibleForTesting
  static Future<void> resetForTesting({bool deleteFile = false}) async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    _pathOverride ??= join(
      Directory.systemTemp.createTempSync('expense_db_test_').path,
      _defaultFileName,
    );
    if (deleteFile) {
      await deleteDatabase(_pathOverride!);
    }
  }

  /// Deletes local SQLite file after closing the handle (different Firebase account).
  Future<void> wipeLocalDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    await deleteDatabase(await _databasePath());
  }

  /// Whether the ledger holds anything the user entered (transactions or IOUs).
  ///
  /// Default rows seeded on create (Cash account, built-in categories) do not count.
  Future<bool> hasUserData() async {
    final db = await database;
    for (final table in const [
      'expenses',
      'incomes',
      'transfers',
      'udhar',
      'recurring_templates',
      'category_budgets',
    ]) {
      final rows = await db.rawQuery('SELECT 1 FROM $table LIMIT 1');
      if (rows.isNotEmpty) return true;
    }
    final accounts = await db.rawQuery(
      "SELECT 1 FROM accounts WHERE id != 'cash' OR balance != 0 LIMIT 1",
    );
    return accounts.isNotEmpty;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB(await _databasePath());
    return _database!;
  }

  Future<Database> _initDB(String path) async {
    return openDatabase(
      path,
      version: 7,
      onConfigure: (db) async {
        // Rebuilding tables (v7) must not trip over foreign keys that point at
        // a table mid-swap, and PRAGMA foreign_keys is a no-op inside the
        // upgrade transaction. So enforcement stays off while upgrading and
        // [onOpen] switches it on once the upgrade has committed.
        final version = await db.getVersion();
        final upgrading = version > 0 && version < 7;
        await db.execute('PRAGMA foreign_keys = ${upgrading ? 'OFF' : 'ON'}');
      },
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
      onOpen: (db) => db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  /// Runs [action] in a single SQLite transaction.
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await database;
    return db.transaction(action);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Incomes table
      await db.execute('''
        CREATE TABLE incomes (
          id TEXT PRIMARY KEY,
          amount REAL NOT NULL,
          category TEXT NOT NULL,
          accountId TEXT NOT NULL,
          date TEXT NOT NULL,
          note TEXT,
          createdAt TEXT NOT NULL,
          FOREIGN KEY (accountId) REFERENCES accounts (id)
        )
      ''');
    }

    if (oldVersion < 3) {
      // Categories table
      await db.execute('''
        CREATE TABLE categories (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          iconCode INTEGER NOT NULL,
          colorValue INTEGER NOT NULL,
          isEnabled INTEGER NOT NULL DEFAULT 1,
          isSystem INTEGER NOT NULL DEFAULT 0,
          createdAt TEXT NOT NULL
        )
      ''');

      // Insert default categories
      final now = DateTime.now().toIso8601String();
      final defaultCategories = [
        {
          'id': 'food',
          'name': 'Food',
          'iconCode': 0xe532,
          'colorValue': 0xFFE57373,
          'isSystem': 1,
        }, // Icons.restaurant
        {
          'id': 'travel',
          'name': 'Travel',
          'iconCode': 0xe1d7,
          'colorValue': 0xFF64B5F6,
          'isSystem': 1,
        }, // Icons.directions_car
        {
          'id': 'rent',
          'name': 'Rent',
          'iconCode': 0xe318,
          'colorValue': 0xFF81C784,
          'isSystem': 1,
        }, // Icons.home
        {
          'id': 'shopping',
          'name': 'Shopping',
          'iconCode': 0xe59a,
          'colorValue': 0xFFBA68C8,
          'isSystem': 1,
        }, // Icons.shopping_bag
        {
          'id': 'other',
          'name': 'Other',
          'iconCode': 0xe402,
          'colorValue': 0xFF90A4AE,
          'isSystem': 1,
        }, // Icons.more_horiz
      ];

      for (final cat in defaultCategories) {
        await db.insert('categories', {
          ...cat,
          'isEnabled': 1,
          'createdAt': now,
        });
      }
    }

    if (oldVersion < 4) {
      await db.execute('ALTER TABLE expenses ADD COLUMN attachmentPath TEXT');
      await db.execute('''
        CREATE TABLE category_budgets (
          categoryId TEXT NOT NULL,
          year INTEGER NOT NULL,
          month INTEGER NOT NULL,
          limitAmount REAL NOT NULL,
          PRIMARY KEY (categoryId, year, month),
          FOREIGN KEY (categoryId) REFERENCES categories (id)
        )
      ''');
      await db.execute('''
        CREATE TABLE recurring_templates (
          id TEXT PRIMARY KEY,
          kind TEXT NOT NULL,
          amount REAL NOT NULL,
          categoryRef TEXT NOT NULL,
          accountId TEXT NOT NULL,
          note TEXT,
          frequency TEXT NOT NULL,
          createdAt TEXT NOT NULL,
          FOREIGN KEY (accountId) REFERENCES accounts (id)
        )
      ''');
    }

    if (oldVersion < 5) {
      await db.rawUpdate(
        'UPDATE categories SET iconCode = ? WHERE id = ? AND iconCode = ?',
        [0xe1d7, 'travel', 0xe1d5],
      );
      await db.rawUpdate(
        'UPDATE categories SET iconCode = ? WHERE id = ? AND iconCode = ?',
        [0xe59a, 'shopping', 0xe59c],
      );
    }

    if (oldVersion < 6) {
      await normalizeLegacyExpenseCategories(db);
      await _createIndexes(db);
    }

    if (oldVersion < 7) {
      await _convertMoneyToMinorUnits(db);
      // Dropping the old tables dropped their indexes.
      await _createIndexes(db);
    }
  }

  /// Money columns per table: INTEGER minor units since schema v7.
  static const Map<String, List<String>> moneyColumns = {
    'accounts': ['balance'],
    'expenses': ['amount'],
    'incomes': ['amount'],
    'transfers': ['amount'],
    'udhar': ['amount', 'paidAmount'],
    'udhar_settlements': ['amount'],
    'category_budgets': ['limitAmount'],
    'recurring_templates': ['amount'],
  };

  /// Current table definitions. Each takes an optional name override so the
  /// v7 migration can build `<table>_new` from the same SQL.
  static final Map<String, String Function(String?)> _currentTables = {
    'accounts': (n) =>
        """
      CREATE TABLE ${n ?? 'accounts'} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )""",
    'categories': (n) =>
        """
      CREATE TABLE ${n ?? 'categories'} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        iconCode INTEGER NOT NULL,
        colorValue INTEGER NOT NULL,
        isEnabled INTEGER NOT NULL DEFAULT 1,
        isSystem INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL
      )""",
    'expenses': (n) =>
        """
      CREATE TABLE ${n ?? 'expenses'} (
        id TEXT PRIMARY KEY,
        amount INTEGER NOT NULL,
        category TEXT NOT NULL, -- category id
        accountId TEXT NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        createdAt TEXT NOT NULL,
        attachmentPath TEXT,
        FOREIGN KEY (accountId) REFERENCES accounts (id),
        FOREIGN KEY (category) REFERENCES categories (id)
      )""",
    'transfers': (n) =>
        """
      CREATE TABLE ${n ?? 'transfers'} (
        id TEXT PRIMARY KEY,
        fromAccountId TEXT NOT NULL,
        toAccountId TEXT NOT NULL,
        amount INTEGER NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (fromAccountId) REFERENCES accounts (id),
        FOREIGN KEY (toAccountId) REFERENCES accounts (id)
      )""",
    'udhar': (n) =>
        """
      CREATE TABLE ${n ?? 'udhar'} (
        id TEXT PRIMARY KEY,
        personName TEXT NOT NULL,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        paidAmount INTEGER NOT NULL DEFAULT 0,
        accountId TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        date TEXT NOT NULL,
        note TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (accountId) REFERENCES accounts (id)
      )""",
    'udhar_settlements': (n) =>
        """
      CREATE TABLE ${n ?? 'udhar_settlements'} (
        id TEXT PRIMARY KEY,
        udharId TEXT NOT NULL,
        amount INTEGER NOT NULL,
        accountId TEXT NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (udharId) REFERENCES udhar (id),
        FOREIGN KEY (accountId) REFERENCES accounts (id)
      )""",
    'incomes': (n) =>
        """
      CREATE TABLE ${n ?? 'incomes'} (
        id TEXT PRIMARY KEY,
        amount INTEGER NOT NULL,
        category TEXT NOT NULL,
        accountId TEXT NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (accountId) REFERENCES accounts (id)
      )""",
    'category_budgets': (n) =>
        """
      CREATE TABLE ${n ?? 'category_budgets'} (
        categoryId TEXT NOT NULL,
        year INTEGER NOT NULL,
        month INTEGER NOT NULL,
        limitAmount INTEGER NOT NULL,
        PRIMARY KEY (categoryId, year, month),
        FOREIGN KEY (categoryId) REFERENCES categories (id)
      )""",
    'recurring_templates': (n) =>
        """
      CREATE TABLE ${n ?? 'recurring_templates'} (
        id TEXT PRIMARY KEY,
        kind TEXT NOT NULL,
        amount INTEGER NOT NULL,
        categoryRef TEXT NOT NULL,
        accountId TEXT NOT NULL,
        note TEXT,
        frequency TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (accountId) REFERENCES accounts (id)
      )""",
  };

  /// v7: rewrites every money column from decimal REAL to INTEGER minor units.
  ///
  /// SQLite cannot change a column type in place, so each table is rebuilt
  /// (create new, copy with conversion, drop old, rename). Foreign keys are
  /// off during the upgrade (see [_initDB]).
  static Future<void> _convertMoneyToMinorUnits(DatabaseExecutor db) async {
    for (final entry in moneyColumns.entries) {
      final table = entry.key;
      final money = entry.value.toSet();
      final columns = [
        for (final c in await db.rawQuery('PRAGMA table_info($table)'))
          c['name'] as String,
      ];
      final select = columns
          .map(
            (c) => money.contains(c) ? 'CAST(ROUND($c * 100) AS INTEGER)' : c,
          )
          .join(', ');
      final temp = '${table}_new';
      await db.execute('DROP TABLE IF EXISTS $temp');
      await db.execute(_currentTables[table]!(temp));
      await db.execute(
        'INSERT INTO $temp (${columns.join(', ')}) SELECT $select FROM $table',
      );
      await db.execute('DROP TABLE $table');
      await db.execute('ALTER TABLE $temp RENAME TO $table');
    }
  }

  static const List<String> _indexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses (date)',
    'CREATE INDEX IF NOT EXISTS idx_expenses_account ON expenses (accountId)',
    'CREATE INDEX IF NOT EXISTS idx_expenses_category ON expenses (category)',
    'CREATE INDEX IF NOT EXISTS idx_incomes_date ON incomes (date)',
    'CREATE INDEX IF NOT EXISTS idx_incomes_account ON incomes (accountId)',
    'CREATE INDEX IF NOT EXISTS idx_transfers_date ON transfers (date)',
    'CREATE INDEX IF NOT EXISTS idx_udhar_settlements_udhar '
        'ON udhar_settlements (udharId)',
  ];

  static Future<void> _createIndexes(DatabaseExecutor db) async {
    for (final sql in _indexStatements) {
      await db.execute(sql);
    }
  }

  /// Rewrites expenses that still store a category *name* (pre-v3 data or old
  /// backups) to the matching category id, so joins can use `c.id` only.
  /// Rows with no matching category are left as they are.
  static Future<void> normalizeLegacyExpenseCategories(
    DatabaseExecutor db,
  ) async {
    await db.rawUpdate('''
      UPDATE expenses
      SET category = (
        SELECT c.id FROM categories c
        WHERE c.name = expenses.category COLLATE NOCASE
        ORDER BY c.isSystem DESC
        LIMIT 1
      )
      WHERE category NOT IN (SELECT id FROM categories)
        AND EXISTS (
          SELECT 1 FROM categories c
          WHERE c.name = expenses.category COLLATE NOCASE
        )
    ''');
  }

  Future<void> _createDB(Database db, int version) async {
    for (final ddl in _currentTables.values) {
      await db.execute(ddl(null));
    }

    // Default categories
    final now = DateTime.now().toIso8601String();
    final defaultCategories = [
      {
        'id': 'food',
        'name': 'Food',
        'iconCode': 0xe532,
        'colorValue': 0xFFE57373,
        'isSystem': 1,
      },
      {
        'id': 'travel',
        'name': 'Travel',
        'iconCode': 0xe1d7,
        'colorValue': 0xFF64B5F6,
        'isSystem': 1,
      },
      {
        'id': 'rent',
        'name': 'Rent',
        'iconCode': 0xe318,
        'colorValue': 0xFF81C784,
        'isSystem': 1,
      },
      {
        'id': 'shopping',
        'name': 'Shopping',
        'iconCode': 0xe59a,
        'colorValue': 0xFFBA68C8,
        'isSystem': 1,
      },
      {
        'id': 'other',
        'name': 'Other',
        'iconCode': 0xe402,
        'colorValue': 0xFF90A4AE,
        'isSystem': 1,
      },
    ];

    for (final cat in defaultCategories) {
      await db.insert('categories', {...cat, 'isEnabled': 1, 'createdAt': now});
    }

    await _createIndexes(db);

    // Insert default accounts
    await db.insert('accounts', {
      'id': 'cash',
      'name': 'Cash',
      'type': 'cash',
      'balance': 0,
      'createdAt': now,
      'updatedAt': now,
    });
  }

  // Generic CRUD operations

  Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    return db.insert(table, data);
  }

  Future<List<Map<String, dynamic>>> queryAll(String table) async {
    final db = await database;
    return db.query(table);
  }

  Future<List<Map<String, dynamic>>> queryWhere(
    String table,
    String where,
    List<dynamic> whereArgs,
  ) async {
    final db = await database;
    return db.query(table, where: where, whereArgs: whereArgs);
  }

  Future<Map<String, dynamic>?> queryById(String table, String id) async {
    final db = await database;
    final results = await db.query(table, where: 'id = ?', whereArgs: [id]);
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> update(String table, Map<String, dynamic> data, String id) async {
    final db = await database;
    return db.update(table, data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> delete(String table, String id) async {
    final db = await database;
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateAccountBalance(String accountId, double newBalance) async {
    final db = await database;
    await db.update(
      'accounts',
      {
        'balance': toMinor(newBalance),
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [accountId],
    );
  }

  Future<List<Map<String, dynamic>>> getExpensesByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await database;
    return db.query(
      'expenses',
      where: 'date >= ? AND date < ?',
      whereArgs: [start.toIso8601String(), exclusiveEnd(end).toIso8601String()],
      orderBy: 'date DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getUdharSettlements(String udharId) async {
    final db = await database;
    return db.query(
      'udhar_settlements',
      where: 'udharId = ?',
      whereArgs: [udharId],
      orderBy: 'date DESC',
    );
  }

  /// Closes the connection if one is open (does not open one just to close it).
  Future<void> close() async {
    final db = _database;
    _database = null;
    await db?.close();
  }
}
