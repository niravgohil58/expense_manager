import 'package:expense_app/core/di/app_dependencies.dart';
import 'package:expense_app/core/preferences/app_preferences.dart';
import 'package:expense_app/presentation/providers/account_provider.dart';
import 'package:expense_app/presentation/providers/auth_provider.dart';
import 'package:expense_app/presentation/providers/budget_provider.dart';
import 'package:expense_app/presentation/providers/category_provider.dart';
import 'package:expense_app/presentation/providers/expense_provider.dart';
import 'package:expense_app/presentation/providers/income_provider.dart';
import 'package:expense_app/presentation/providers/recurring_provider.dart';
import 'package:expense_app/presentation/providers/udhar_provider.dart';

/// Providers wired to a fresh [AppDependencies] on the test database.
AccountProvider testAccountProvider([AppDependencies? deps]) =>
    AccountProvider(repository: (deps ?? AppDependencies()).accounts);

CategoryProvider testCategoryProvider([AppDependencies? deps]) =>
    CategoryProvider(repository: (deps ?? AppDependencies()).categories);

BudgetProvider testBudgetProvider([AppDependencies? deps]) =>
    BudgetProvider(repository: (deps ?? AppDependencies()).budgets);

RecurringProvider testRecurringProvider([AppDependencies? deps]) {
  final d = deps ?? AppDependencies();
  return RecurringProvider(
    recurringRepository: d.recurring,
    expenseRepository: d.expenses,
    incomeRepository: d.incomes,
    categoryRepository: d.categories,
  );
}

ExpenseProvider testExpenseProvider({
  AccountProvider? accountProvider,
  int pageSize = 50,
}) {
  final deps = AppDependencies();
  return ExpenseProvider(
    repository: deps.expenses,
    budgetRepository: deps.budgets,
    accountProvider: accountProvider ?? testAccountProvider(deps),
    pageSize: pageSize,
  );
}

IncomeProvider testIncomeProvider({
  AccountProvider? accountProvider,
  int pageSize = 50,
}) {
  final deps = AppDependencies();
  return IncomeProvider(
    repository: deps.incomes,
    accountProvider: accountProvider ?? testAccountProvider(deps),
    pageSize: pageSize,
  );
}

UdharProvider testUdharProvider({AccountProvider? accountProvider}) {
  final deps = AppDependencies();
  return UdharProvider(
    repository: deps.udhar,
    accountProvider: accountProvider ?? testAccountProvider(deps),
  );
}

AuthProvider testAuthProvider(AppPreferences prefs) {
  final deps = AppDependencies();
  return AuthProvider(
    prefs: prefs,
    firebaseAuthEnabled: false,
    databaseHelper: deps.databaseHelper,
    backupService: deps.backups,
  );
}
