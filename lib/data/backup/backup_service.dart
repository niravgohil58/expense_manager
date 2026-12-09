import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/database/database_helper.dart';
import '../../core/money/money.dart';
import 'backup_crypto.dart';
import 'backup_exceptions.dart';
import 'backup_schema.dart';

export 'backup_exceptions.dart';

/// Export/import full local DB as JSON (replace-all import).
///
/// Export writes only with [dart:io] + `path_provider` (no share/JNI plugins)
/// so it works on devices where `libdartjni.so` fails for FFI-based sharing.
class BackupService {
  BackupService(this._dbHelper);

  final DatabaseHelper _dbHelper;

  static const List<String> _tablesOrderedForInsert = [
    'accounts',
    'categories',
    'category_budgets',
    'recurring_templates',
    'expenses',
    'transfers',
    'incomes',
    'udhar',
    'udhar_settlements',
  ];

  /// FK-safe delete order (children before parents).
  static const List<String> _tablesOrderedForDelete = [
    'udhar_settlements',
    'udhar',
    'transfers',
    'expenses',
    'incomes',
    'category_budgets',
    'recurring_templates',
    'categories',
    'accounts',
  ];

  /// Builds backup map from database rows (table → list of column maps).
  Future<Map<String, dynamic>> buildBackupPayload() async {
    final db = await _dbHelper.database;
    final map = <String, dynamic>{
      'schemaVersion': kBackupSchemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'app': kBackupAppId,
    };

    for (final table in _tablesOrderedForInsert) {
      final rows = await db.query(table);
      map[table] = rows;
    }

    return map;
  }

  String encodePrettyJson(Map<String, dynamic> payload) {
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Writes JSON under app documents and returns the absolute path.
  ///
  /// Does not use sharing plugins (avoids JNI `libdartjni.so` issues on some
  /// Android builds). User can copy the path, upload via Files/Drive, etc.
  ///
  /// With a [passphrase] the file is encrypted (AES-256-GCM) and named
  /// `*.encrypted.json`; without one it is plain JSON.
  Future<String> exportToDocumentsFile({String? passphrase}) async {
    final payload = await buildBackupPayload();
    var jsonStr = encodePrettyJson(payload);
    if (passphrase != null) {
      jsonStr = await BackupCrypto.encrypt(jsonStr, passphrase);
    }
    final docsDir = await getApplicationDocumentsDirectory();
    final safeStamp = DateTime.now().toIso8601String().replaceAll(
      RegExp(r'[:.]'),
      '-',
    );
    final suffix = passphrase != null ? '.encrypted' : '';
    final fileName = 'expense_manager_backup_$safeStamp$suffix.json';
    final path = p.join(docsDir.path, fileName);
    await File(path).writeAsString(jsonStr);
    return path;
  }

  int _schemaVersionFromJson(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    throw BackupFormatException('Missing or invalid schemaVersion.');
  }

  /// Parses and validates JSON string from a backup file.
  Map<String, dynamic> parseAndValidate(String jsonString) {
    final dynamic decoded = jsonDecode(jsonString);
    if (decoded is! Map) {
      throw BackupFormatException('Backup root must be a JSON object.');
    }
    final decodedMap = Map<String, dynamic>.from(decoded);

    final app = decodedMap['app'];
    if (app != kBackupAppId) {
      throw BackupFormatException(
        'Unknown backup source (expected app: $kBackupAppId).',
      );
    }

    final version = _schemaVersionFromJson(decodedMap['schemaVersion']);
    if (version < 1 || version > kBackupSchemaVersion) {
      throw BackupFormatException(
        'Unsupported schemaVersion: $version (max $kBackupSchemaVersion).',
      );
    }

    for (final table in _tablesOrderedForInsert) {
      final v = decodedMap[table];
      if (v != null && v is! List) {
        throw BackupFormatException('Invalid table payload: $table');
      }
    }

    final accounts = decodedMap['accounts'];
    if (accounts is! List || accounts.isEmpty) {
      throw BackupFormatException('Backup must include at least one account.');
    }

    return decodedMap;
  }

  /// Clears all user tables and inserts rows from [payload]. Runs in one transaction.
  Future<void> importReplaceAll(Map<String, dynamic> payload) async {
    final db = await _dbHelper.database;
    final legacyMoney =
        _schemaVersionFromJson(payload['schemaVersion']) <
        kBackupMinorUnitsSince;

    await db.transaction((txn) async {
      final schema = <String, _TableSchema>{};
      for (final table in _tablesOrderedForInsert) {
        schema[table] = await _readSchema(txn, table);
      }

      for (final table in _tablesOrderedForDelete) {
        await txn.delete(table);
      }

      for (final table in _tablesOrderedForInsert) {
        final raw = payload[table];
        if (raw == null) continue;
        final list = raw as List<dynamic>;
        final cols = schema[table]!;
        for (var i = 0; i < list.length; i++) {
          final row = list[i];
          if (row is! Map) {
            throw BackupFormatException('Invalid row in $table');
          }
          // Keep only columns this app version knows; unknown ones (e.g. from
          // a newer build) are dropped instead of failing the whole restore.
          final map = <String, dynamic>{
            for (final e in row.entries)
              if (cols.columns.contains(e.key)) e.key as String: e.value,
          };
          final missing = cols.required.where((c) => map[c] == null);
          if (missing.isNotEmpty) {
            throw BackupFormatException(
              'Row ${i + 1} in $table is missing: ${missing.join(', ')}',
            );
          }
          for (final column
              in DatabaseHelper.moneyColumns[table] ?? const <String>[]) {
            map[column] = _moneyToMinor(map[column], legacyMoney, table, i + 1);
          }
          if (table == 'expenses') {
            map['attachmentPath'] = await _existingFileOrNull(
              map['attachmentPath'],
            );
          }
          await txn.insert(table, map);
        }
      }

      // Old backups may still store category names on expenses.
      await DatabaseHelper.normalizeLegacyExpenseCategories(txn);
    });
  }

  /// Converts one backup amount to integer minor units.
  ///
  /// Old backups hold decimals and are scaled; current ones must already be
  /// whole numbers, otherwise the file is corrupt (or from a mismatched app).
  static int _moneyToMinor(
    Object? value,
    bool legacyDecimal,
    String table,
    int rowNumber,
  ) {
    if (value is! num || !value.isFinite) {
      throw BackupFormatException('Row $rowNumber in $table has a bad amount.');
    }
    if (legacyDecimal) return toMinor(value.toDouble());
    if (value != value.round()) {
      throw BackupFormatException(
        'Row $rowNumber in $table has a non-integer amount.',
      );
    }
    return value.round();
  }

  /// Column names of [table], plus NOT NULL columns without a default.
  static Future<_TableSchema> _readSchema(
    DatabaseExecutor db,
    String table,
  ) async {
    final info = await db.rawQuery('PRAGMA table_info($table)');
    final columns = <String>{};
    final required = <String>{};
    for (final c in info) {
      final name = c['name'] as String;
      columns.add(name);
      if (c['notnull'] == 1 && c['dflt_value'] == null) required.add(name);
    }
    return _TableSchema(columns, required);
  }

  /// Receipt images are not part of the backup: drop links to files that do
  /// not exist on this device so the UI does not show broken attachments.
  static Future<String?> _existingFileOrNull(Object? path) async {
    if (path is! String || path.isEmpty) return null;
    try {
      return await File(path).exists() ? path : null;
    } catch (_) {
      return null;
    }
  }

  /// Convenience: validate JSON string then import.
  ///
  /// An encrypted backup needs its [passphrase]; check
  /// [BackupCrypto.isEncrypted] first to know whether to ask for one.
  Future<void> importFromJsonString(
    String jsonString, {
    String? passphrase,
  }) async {
    if (BackupCrypto.isEncrypted(jsonString)) {
      if (passphrase == null) throw BackupPassphraseException(missing: true);
      jsonString = await BackupCrypto.decrypt(jsonString, passphrase);
    }
    final payload = parseAndValidate(jsonString);
    await importReplaceAll(payload);
  }
}

class _TableSchema {
  const _TableSchema(this.columns, this.required);
  final Set<String> columns;
  final Set<String> required;
}
