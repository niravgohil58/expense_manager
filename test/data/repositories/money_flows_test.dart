import 'package:expense_app/core/database/database_helper.dart';
import 'package:expense_app/core/errors/app_exceptions.dart';
import 'package:expense_app/data/models/account_model.dart';
import 'package:expense_app/data/models/income_model.dart';
import 'package:expense_app/data/models/udhar_model.dart';
import 'package:expense_app/data/repositories/account_repository.dart';
import 'package:expense_app/data/repositories/expense_repository.dart';
import 'package:expense_app/data/repositories/income_repository.dart';
import 'package:expense_app/data/repositories/udhar_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<double> _balance(String id) async =>
    (await AccountRepository().getAccountById(id))!.balance;

Future<String> _newBank() async {
  final accounts = AccountRepository();
  await accounts.addAccount(name: 'Bank', type: AccountType.bank, balance: 0);
  return (await accounts.getAllAccounts()).firstWhere((a) => a.name == 'Bank').id;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await DatabaseHelper.resetForTesting(deleteFile: true);
    await AccountRepository().updateBalance('cash', 1000);
  });

  group('transfers', () {
    test('move money and delete restores both balances', () async {
      final bank = await _newBank();
      final repo = ExpenseRepository();
      final t = await repo.addTransfer(
        fromAccountId: 'cash',
        toAccountId: bank,
        amount: 400,
        date: DateTime.now(),
      );
      expect(await _balance('cash'), 600);
      expect(await _balance(bank), 400);

      await repo.deleteTransfer(t.id);
      expect(await _balance('cash'), 1000);
      expect(await _balance(bank), 0);
    });

    test('cannot transfer more than the balance', () async {
      final bank = await _newBank();
      await expectLater(
        ExpenseRepository().addTransfer(
          fromAccountId: 'cash',
          toAccountId: bank,
          amount: 1000.01,
          date: DateTime.now(),
        ),
        throwsA(isA<InsufficientBalanceException>()),
      );
      expect(await _balance('cash'), 1000);
      expect(await _balance(bank), 0);
    });
  });

  group('IOUs', () {
    test('lending, partial and full settlement, then delete', () async {
      final repo = UdharRepository();
      final lent = await repo.addUdhar(
        personName: 'Ravi',
        type: UdharType.dena,
        amount: 300,
        accountId: 'cash',
        date: DateTime.now(),
      );
      expect(await _balance('cash'), 700);

      await repo.addSettlement(
        udharId: lent.id,
        amount: 100,
        accountId: 'cash',
        date: DateTime.now(),
      );
      var u = (await repo.getUdharById(lent.id))!;
      expect(u.status, UdharStatus.partial);
      expect(await _balance('cash'), 800);

      await repo.addSettlement(
        udharId: lent.id,
        amount: 200,
        accountId: 'cash',
        date: DateTime.now(),
      );
      u = (await repo.getUdharById(lent.id))!;
      expect(u.status, UdharStatus.completed);
      expect(await _balance('cash'), 1000);

      await repo.deleteUdhar(lent.id);
      expect(await _balance('cash'), 1000);
      expect(await repo.getSettlementsForUdhar(lent.id), isEmpty);
    });

    test('settling more than is pending is rejected', () async {
      final repo = UdharRepository();
      final lent = await repo.addUdhar(
        personName: 'Asha',
        type: UdharType.dena,
        amount: 50,
        accountId: 'cash',
        date: DateTime.now(),
      );
      await expectLater(
        repo.addSettlement(
          udharId: lent.id,
          amount: 60,
          accountId: 'cash',
          date: DateTime.now(),
        ),
        throwsStateError,
      );
      expect(await _balance('cash'), 950);
    });

    test('deleting a spent borrowing is allowed and goes negative', () async {
      await AccountRepository().updateBalance('cash', 0);
      final repo = UdharRepository();
      final borrowed = await repo.addUdhar(
        personName: 'Meena',
        type: UdharType.lena,
        amount: 200,
        accountId: 'cash',
        date: DateTime.now(),
      );
      await AccountRepository().updateBalance('cash', 50); // spent 150
      await repo.deleteUdhar(borrowed.id);
      expect(await _balance('cash'), -150);
    });
  });

  test('editing income moves the credit to the new account and amount',
      () async {
    final bank = await _newBank();
    final repo = IncomeRepository();
    final now = DateTime.now();
    final income = Income(
      id: 'salary',
      amount: 500,
      category: 'Salary',
      accountId: 'cash',
      date: now,
      createdAt: now,
    );
    await repo.addIncome(income);
    expect(await _balance('cash'), 1500);

    await repo.updateIncomeWithLedger(Income(
      id: 'salary',
      amount: 450,
      category: 'Salary',
      accountId: bank,
      date: now,
      createdAt: now,
    ));
    expect(await _balance('cash'), 1000);
    expect(await _balance(bank), 450);
  });
}
