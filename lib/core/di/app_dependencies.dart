import '../../data/backup/backup_service.dart';
import '../../data/export/csv_export_service.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/budget_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/expense_repository.dart';
import '../../data/repositories/income_repository.dart';
import '../../data/repositories/recurring_repository.dart';
import '../../data/repositories/udhar_repository.dart';
import '../database/database_helper.dart';

/// The app's data layer, built once and handed to providers and screens.
///
/// This is the only place that decides which [DatabaseHelper] the repositories
/// share, so providers never construct their own repositories and tests can
/// swap the whole graph (for example onto another database).
class AppDependencies {
  AppDependencies({DatabaseHelper? databaseHelper})
      : this._(databaseHelper ?? DatabaseHelper.instance);

  AppDependencies._(DatabaseHelper db)
      : databaseHelper = db,
        accounts = AccountRepository(dbHelper: db),
        budgets = BudgetRepository(dbHelper: db),
        categories = CategoryRepository(dbHelper: db),
        recurring = RecurringRepository(dbHelper: db),
        backups = BackupService(db),
        csvExport = CsvExportService(db) {
    expenses = ExpenseRepository(dbHelper: db, accountRepository: accounts);
    incomes = IncomeRepository(databaseHelper: db, accountRepository: accounts);
    udhar = UdharRepository(dbHelper: db, accountRepository: accounts);
  }

  final DatabaseHelper databaseHelper;
  final AccountRepository accounts;
  final BudgetRepository budgets;
  final CategoryRepository categories;
  final RecurringRepository recurring;
  final BackupService backups;
  final CsvExportService csvExport;
  late final ExpenseRepository expenses;
  late final IncomeRepository incomes;
  late final UdharRepository udhar;
}
