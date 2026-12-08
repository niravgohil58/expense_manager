import 'package:expense_app/core/database/database_helper.dart';
import 'package:expense_app/core/preferences/app_preferences.dart';
import 'package:expense_app/data/repositories/account_repository.dart';
import 'package:expense_app/presentation/providers/account_provider.dart';
import 'package:expense_app/presentation/providers/auth_provider.dart';
import 'package:expense_app/presentation/providers/budget_provider.dart';
import 'package:expense_app/presentation/providers/category_provider.dart';
import 'package:expense_app/presentation/providers/expense_provider.dart';
import 'package:expense_app/presentation/providers/income_provider.dart';
import 'package:expense_app/presentation/providers/recurring_provider.dart';
import 'package:expense_app/presentation/providers/udhar_provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Only [uid] is read by the login flow; everything else is unused.
class _FakeUser implements User {
  _FakeUser(this.uid);

  @override
  final String uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late AppPreferences prefs;
  late AuthProvider auth;

  setUp(() async {
    await DatabaseHelper.resetForTesting(deleteFile: true);
    SharedPreferences.setMockInitialValues({});
    prefs = AppPreferences(await SharedPreferences.getInstance());
    auth = AuthProvider(prefs: prefs, firebaseAuthEnabled: false);
  });

  /// Pumps the providers the login flow refreshes and returns a context.
  Future<BuildContext> pumpProviders(WidgetTester tester) async {
    late BuildContext captured;
    final accounts = AccountProvider();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: accounts),
          ChangeNotifierProvider(create: (_) => CategoryProvider()),
          ChangeNotifierProvider(create: (_) => BudgetProvider()),
          ChangeNotifierProvider(create: (_) => RecurringProvider()),
          ChangeNotifierProvider(
            create: (_) => ExpenseProvider(accountProvider: accounts),
          ),
          ChangeNotifierProvider(
            create: (_) => IncomeProvider(accountProvider: accounts),
          ),
          ChangeNotifierProvider(
            create: (_) => UdharProvider(accountProvider: accounts),
          ),
        ],
        child: Builder(builder: (context) {
          captured = context;
          return const SizedBox();
        }),
      ),
    );
    return captured;
  }

  Future<bool> hasData() => DatabaseHelper.instance.hasUserData();

  testWidgets('first login binds the account without asking', (tester) async {
    final context = await pumpProviders(tester);
    var asked = false;
    final ok = await tester.runAsync(() => auth.handleSuccessfulLogin(
          context,
          _FakeUser('A'),
          confirmAccountSwitch: () async {
            asked = true;
            return AccountSwitchChoice.erase;
          },
        ));
    expect(ok, isTrue);
    expect(asked, isFalse);
    expect(prefs.boundLocalDataFirebaseUid, 'A');
  });

  testWidgets('switching account and cancelling keeps the data',
      (tester) async {
    final context = await pumpProviders(tester);
    await tester.runAsync(() async {
      await prefs.setBoundLocalDataFirebaseUid('A');
      await AccountRepository().updateBalance('cash', 42);
    });

    final ok = await tester.runAsync(() => auth.handleSuccessfulLogin(
          context,
          _FakeUser('B'),
          confirmAccountSwitch: () async => AccountSwitchChoice.cancel,
        ));
    expect(ok, isFalse);
    expect(await tester.runAsync(hasData), isTrue);
    expect(prefs.boundLocalDataFirebaseUid, 'A');
  });

  testWidgets('switching account and choosing erase wipes the data',
      (tester) async {
    final context = await pumpProviders(tester);
    await tester.runAsync(() async {
      await prefs.setBoundLocalDataFirebaseUid('A');
      await AccountRepository().updateBalance('cash', 42);
    });

    final ok = await tester.runAsync(() => auth.handleSuccessfulLogin(
          context,
          _FakeUser('B'),
          confirmAccountSwitch: () async => AccountSwitchChoice.erase,
        ));
    expect(ok, isTrue);
    expect(await tester.runAsync(hasData), isFalse);
    expect(prefs.boundLocalDataFirebaseUid, 'B');
  });

  testWidgets('a failed backup erases nothing', (tester) async {
    final context = await pumpProviders(tester);
    await tester.runAsync(() async {
      await prefs.setBoundLocalDataFirebaseUid('A');
      await AccountRepository().updateBalance('cash', 42);
    });

    // No path_provider plugin in tests, so the backup write fails.
    Object? error;
    await tester.runAsync(() async {
      try {
        await auth.handleSuccessfulLogin(
          context,
          _FakeUser('B'),
          confirmAccountSwitch: () async => AccountSwitchChoice.backupAndErase,
        );
      } catch (e) {
        error = e;
      }
    });
    expect(error, isA<AccountSwitchBackupException>());
    expect(await tester.runAsync(hasData), isTrue);
    expect(prefs.boundLocalDataFirebaseUid, 'A');
  });
}
