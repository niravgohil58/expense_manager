import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/database_helper.dart';
import '../../core/money/money.dart';
import '../models/udhar_model.dart';
import '../models/udhar_settlement_model.dart';
import 'account_repository.dart';

/// Repository for Udhar and UdharSettlement database operations
class UdharRepository {
  final DatabaseHelper _dbHelper;
  final Uuid _uuid;
  final AccountRepository _accountRepository;

  UdharRepository({
    DatabaseHelper? dbHelper,
    Uuid? uuid,
    AccountRepository? accountRepository,
  }) : _dbHelper = dbHelper ?? DatabaseHelper.instance,
       _uuid = uuid ?? const Uuid(),
       _accountRepository =
           accountRepository ??
           AccountRepository(dbHelper: dbHelper ?? DatabaseHelper.instance);

  static const String _udharTable = 'udhar';
  static const String _settlementTable = 'udhar_settlements';

  // ============ UDHAR OPERATIONS ============

  /// Add new udhar and adjust account balance atomically.
  Future<Udhar> addUdhar({
    required String personName,
    required UdharType type,
    required double amount,
    required String accountId,
    required DateTime date,
    String? note,
  }) async {
    final now = DateTime.now();
    final udhar = Udhar(
      id: _uuid.v4(),
      personName: personName,
      type: type,
      amount: amount,
      paidAmount: 0,
      accountId: accountId,
      status: UdharStatus.pending,
      date: date,
      note: note,
      createdAt: now,
      updatedAt: now,
    );
    await _dbHelper.transaction((txn) async {
      await txn.insert(_udharTable, udhar.toMap());
      if (type == UdharType.dena) {
        await _accountRepository.applyBalanceDeltaTxn(txn, accountId, -amount);
      } else {
        await _accountRepository.applyBalanceDeltaTxn(txn, accountId, amount);
      }
    });
    return udhar;
  }

  /// Get all udhar records
  Future<List<Udhar>> getAllUdhar() async {
    final maps = await _dbHelper.queryAll(_udharTable);
    return maps.map((map) => Udhar.fromMap(map)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get udhar by id
  Future<Udhar?> getUdharById(String id) async {
    final map = await _dbHelper.queryById(_udharTable, id);
    return map != null ? Udhar.fromMap(map) : null;
  }

  /// Get all udhar of type 'dena' (money given - receivable)
  Future<List<Udhar>> getUdharDena() async {
    final maps = await _dbHelper.queryWhere(_udharTable, 'type = ?', [
      UdharType.dena.name,
    ]);
    return maps.map((map) => Udhar.fromMap(map)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get all udhar of type 'lena' (money taken - payable)
  Future<List<Udhar>> getUdharLena() async {
    final maps = await _dbHelper.queryWhere(_udharTable, 'type = ?', [
      UdharType.lena.name,
    ]);
    return maps.map((map) => Udhar.fromMap(map)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get pending udhar records
  Future<List<Udhar>> getPendingUdhar() async {
    final maps = await _dbHelper.queryWhere(_udharTable, 'status != ?', [
      UdharStatus.completed.name,
    ]);
    return maps.map((map) => Udhar.fromMap(map)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Total still owed for records of [type], summed by the database.
  Future<double> _totalPending(UdharType type) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount - paidAmount), 0) AS total '
      'FROM $_udharTable WHERE type = ?',
      [type.name],
    );
    return fromMinor(rows.first['total'] as num);
  }

  /// Get total pending amount for 'dena' (Aapko Milna Hai)
  Future<double> getTotalPendingDena() => _totalPending(UdharType.dena);

  /// Get total pending amount for 'lena' (Aapko Dena Hai)
  Future<double> getTotalPendingLena() => _totalPending(UdharType.lena);

  /// Update udhar
  Future<void> updateUdhar(Udhar udhar) async {
    await _dbHelper.update(_udharTable, udhar.toMap(), udhar.id);
  }

  /// Delete udhar, reverse all ledger effects, remove settlements.
  ///
  /// Reversals may take a balance below zero (e.g. borrowed money already
  /// spent): deleting a record must always be possible.
  Future<void> deleteUdhar(String id) async {
    await _dbHelper.transaction((txn) async {
      final udharRows = await txn.query(
        _udharTable,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (udharRows.isEmpty) return;
      final udhar = Udhar.fromMap(udharRows.first);
      final settlements = (await txn.query(
        _settlementTable,
        where: 'udharId = ?',
        whereArgs: [id],
      )).map(UdharSettlement.fromMap).toList();

      for (final s in settlements) {
        await _reverseSettlementBalance(txn, udhar.type, s);
        await txn.delete(_settlementTable, where: 'id = ?', whereArgs: [s.id]);
      }
      await _reversePrincipal(txn, udhar);
      await txn.delete(_udharTable, where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> _reverseSettlementBalance(
    Transaction txn,
    UdharType type,
    UdharSettlement s,
  ) async {
    if (type == UdharType.dena) {
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        s.accountId,
        -s.amount,
        allowNegative: true,
      );
    } else {
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        s.accountId,
        s.amount,
        allowNegative: true,
      );
    }
  }

  Future<void> _reversePrincipal(Transaction txn, Udhar udhar) async {
    if (udhar.type == UdharType.dena) {
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        udhar.accountId,
        udhar.amount,
        allowNegative: true,
      );
    } else {
      await _accountRepository.applyBalanceDeltaTxn(
        txn,
        udhar.accountId,
        -udhar.amount,
        allowNegative: true,
      );
    }
  }

  // ============ SETTLEMENT OPERATIONS ============

  /// Add settlement, update udhar, adjust balance atomically.
  Future<UdharSettlement> addSettlement({
    required String udharId,
    required double amount,
    required String accountId,
    required DateTime date,
    String? note,
  }) async {
    final settlement = UdharSettlement(
      id: _uuid.v4(),
      udharId: udharId,
      amount: amount,
      accountId: accountId,
      date: date,
      note: note,
      createdAt: DateTime.now(),
    );

    await _dbHelper.transaction((txn) async {
      final udharRows = await txn.query(
        _udharTable,
        where: 'id = ?',
        whereArgs: [udharId],
      );
      if (udharRows.isEmpty) {
        throw StateError('Udhar not found: $udharId');
      }
      final udhar = Udhar.fromMap(udharRows.first);
      // Whole minor units, so the comparisons are exact.
      final pendingMinor = toMinor(udhar.amount) - toMinor(udhar.paidAmount);
      if (toMinor(amount) > pendingMinor) {
        throw StateError('Settlement exceeds pending amount');
      }

      await txn.insert(_settlementTable, settlement.toMap());

      final newPaidMinor = toMinor(udhar.paidAmount) + toMinor(amount);
      final newPaidAmount = fromMinor(newPaidMinor);
      final newStatus = newPaidMinor >= toMinor(udhar.amount)
          ? UdharStatus.completed
          : UdharStatus.partial;

      await txn.update(
        _udharTable,
        udhar
            .copyWith(
              paidAmount: newPaidAmount,
              status: newStatus,
              updatedAt: DateTime.now(),
            )
            .toMap(),
        where: 'id = ?',
        whereArgs: [udharId],
      );

      if (udhar.type == UdharType.dena) {
        await _accountRepository.applyBalanceDeltaTxn(txn, accountId, amount);
      } else {
        await _accountRepository.applyBalanceDeltaTxn(txn, accountId, -amount);
      }
    });

    return settlement;
  }

  /// Get all settlements for an udhar
  Future<List<UdharSettlement>> getSettlementsForUdhar(String udharId) async {
    final maps = await _dbHelper.getUdharSettlements(udharId);
    return maps.map((map) => UdharSettlement.fromMap(map)).toList();
  }

  /// Remove settlement and reverse its ledger and udhar paid amount.
  Future<void> deleteSettlement(String settlementId) async {
    await _dbHelper.transaction((txn) async {
      final rows = await txn.query(
        _settlementTable,
        where: 'id = ?',
        whereArgs: [settlementId],
      );
      if (rows.isEmpty) return;
      final settlement = UdharSettlement.fromMap(rows.first);

      final udharRows = await txn.query(
        _udharTable,
        where: 'id = ?',
        whereArgs: [settlement.udharId],
      );
      if (udharRows.isEmpty) {
        throw StateError('Udhar missing for settlement');
      }
      final udhar = Udhar.fromMap(udharRows.first);

      if (udhar.type == UdharType.dena) {
        await _accountRepository.applyBalanceDeltaTxn(
          txn,
          settlement.accountId,
          -settlement.amount,
          allowNegative: true,
        );
      } else {
        await _accountRepository.applyBalanceDeltaTxn(
          txn,
          settlement.accountId,
          settlement.amount,
          allowNegative: true,
        );
      }

      final totalMinor = toMinor(udhar.amount);
      final newPaidMinor =
          (toMinor(udhar.paidAmount) - toMinor(settlement.amount))
              .clamp(0, totalMinor);
      final newPaid = fromMinor(newPaidMinor);
      final UdharStatus newStatus;
      if (newPaidMinor == 0) {
        newStatus = UdharStatus.pending;
      } else if (newPaidMinor >= totalMinor) {
        newStatus = UdharStatus.completed;
      } else {
        newStatus = UdharStatus.partial;
      }

      await txn.update(
        _udharTable,
        udhar
            .copyWith(
              paidAmount: newPaid,
              status: newStatus,
              updatedAt: DateTime.now(),
            )
            .toMap(),
        where: 'id = ?',
        whereArgs: [udhar.id],
      );

      await txn.delete(
        _settlementTable,
        where: 'id = ?',
        whereArgs: [settlementId],
      );
    });
  }
}
