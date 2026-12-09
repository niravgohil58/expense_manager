import 'dart:async';

import 'package:flutter/foundation.dart' hide Category;

import '../../core/errors/app_exceptions.dart';
import '../../core/formatting/app_currency.dart';
import '../../core/notifications/local_notification_service.dart';
import '../../core/preferences/app_preferences.dart';
import '../../data/models/category_model.dart';
import '../../data/models/expense_model.dart';
import '../../data/models/transfer_model.dart';
import '../../data/query/expense_filters.dart';
import '../../data/repositories/budget_repository.dart';
import '../../data/repositories/expense_repository.dart';
import 'account_provider.dart';

/// Provider for managing expense and transfer state
class ExpenseProvider extends ChangeNotifier {
  final ExpenseRepository _repository;
  final AccountProvider _accountProvider;

  ExpenseProvider({
    ExpenseRepository? repository,
    required AccountProvider accountProvider,
    this.appPreferences,
  })  : _repository = repository ?? ExpenseRepository(),
        _accountProvider = accountProvider;

  final AppPreferences? appPreferences;

  List<Expense> _expenses = [];
  /// Rows matching [ExpenseFilters] for the Expenses tab list only.
  List<Expense> _expensesForList = [];
  List<Transfer> _transfers = [];
  bool _isLoading = false;
  String? _error;
  ExpenseFilters _expenseListFilters = ExpenseFilters.none;

  // Getters
  /// Full DB snapshot (home totals, edit/delete lookups).
  List<Expense> get expenses => _expenses;

  /// Filtered view for [ExpenseListScreen].
  List<Expense> get expensesForList => _expensesForList;

  List<Transfer> get transfers => _transfers;
  bool get isLoading => _isLoading;
  String? get error => _error;
  ExpenseFilters get expenseFilters => _expenseListFilters;

  /// Get recent expenses (last 10)
  List<Expense> get recentExpenses =>
      _expenses.take(10).toList();

  double _currentMonthTotal = 0;

  /// First day of the month [_currentMonthTotal] was computed for.
  DateTime? _monthTotalFor;
  bool _monthTotalRefreshing = false;

  /// Total spent this month, summed by the database on each load.
  ///
  /// If the calendar month rolls over while the app stays open, the next read
  /// returns the old figure once and refreshes in the background.
  double get currentMonthTotal {
    final now = DateTime.now();
    final seen = _monthTotalFor;
    if (!_monthTotalRefreshing &&
        (seen == null || seen.year != now.year || seen.month != now.month)) {
      unawaited(_reloadMonthTotal().then((_) => notifyListeners()));
    }
    return _currentMonthTotal;
  }

  Future<void> _reloadMonthTotal() async {
    _monthTotalRefreshing = true;
    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
      _currentMonthTotal = await _repository.getTotalExpenses(start, end);
      _monthTotalFor = start;
    } catch (e) {
      debugPrint('[ExpenseProvider] month total failed: $e');
    } finally {
      _monthTotalRefreshing = false;
    }
  }

  /// Replace expense list filters and reload list query (home/report unaffected).
  Future<void> setExpenseFilters(ExpenseFilters filters) async {
    _expenseListFilters = filters;
    try {
      _expensesForList =
          await _repository.getExpensesFiltered(_expenseListFilters);
    } catch (e) {
      _error = 'Failed to filter expenses: $e';
    }
    notifyListeners();
  }

  /// Clear expense list filters.
  Future<void> clearExpenseFilters() async {
    await setExpenseFilters(ExpenseFilters.none);
  }

  Future<void> _reloadExpenseListQuery() async {
    _expensesForList =
        await _repository.getExpensesFiltered(_expenseListFilters);
  }

  /// Load all expenses
  Future<void> loadExpenses({bool showLoading = true}) async {
    if (showLoading) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    } else {
      _error = null;
    }

    try {
      _expenses = await _repository.getAllExpenses();
      await _reloadExpenseListQuery();
      await _reloadMonthTotal();
    } catch (e) {
      _error = 'Failed to load expenses: $e';
    } finally {
      if (showLoading) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  /// Load all transfers
  Future<void> loadTransfers({bool showLoading = true}) async {
    if (showLoading) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    } else {
      _error = null;
    }

    try {
      _transfers = await _repository.getAllTransfers();
    } catch (e) {
      _error = 'Failed to load transfers: $e';
    } finally {
      if (showLoading) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  /// Load all data
  Future<void> loadAll({bool showLoading = true}) async {
    await loadExpenses(showLoading: showLoading);
    await loadTransfers(showLoading: showLoading);
  }

  /// Add new expense
  Future<bool> addExpense({
    required double amount,
    required Category category,
    required String accountId,
    required DateTime date,
    String? note,
    String? attachmentPath,
  }) async {
    try {
      await _repository.addExpense(
        amount: amount,
        category: category,
        accountId: accountId,
        date: date,
        note: note,
        attachmentPath: attachmentPath,
      );
      await loadExpenses(showLoading: false);
      await _accountProvider.loadAccounts(showLoading: false);

      // Budget exceeded check.
      await _checkBudgetExceeded(category, date);

      // Reset inactivity reminder (user is active).
      _resetInactivityReminder();

      return true;
    } on InsufficientBalanceException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Failed to add expense: $e';
      notifyListeners();
      return false;
    }
  }

  /// Update expense
  Future<bool> updateExpense(Expense updatedExpense) async {
    try {
      await _repository.updateExpenseWithLedger(updatedExpense);

      await loadExpenses(showLoading: false);
      await _accountProvider.loadAccounts(showLoading: false);
      return true;
    } on InsufficientBalanceException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Failed to update expense: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete expense
  Future<bool> deleteExpense(String id) async {
    try {
      await _repository.deleteExpenseWithLedger(id);
      await loadExpenses(showLoading: false);
      await _accountProvider.loadAccounts(showLoading: false);
      return true;
    } catch (e) {
      _error = 'Failed to delete expense: $e';
      notifyListeners();
      return false;
    }
  }

  /// Add new transfer
  Future<bool> addTransfer({
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    required DateTime date,
    String? note,
  }) async {
    if (fromAccountId == toAccountId) {
      _error = 'Cannot transfer to the same account';
      notifyListeners();
      return false;
    }

    try {
      await _repository.addTransfer(
        fromAccountId: fromAccountId,
        toAccountId: toAccountId,
        amount: amount,
        date: date,
        note: note,
      );
      await loadTransfers(showLoading: false);
      await _accountProvider.loadAccounts(showLoading: false);
      return true;
    } on InsufficientBalanceException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Failed to add transfer: $e';
      notifyListeners();
      return false;
    }
  }

  /// Get expenses by date range
  Future<List<Expense>> getExpensesByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    return _repository.getExpensesByDateRange(start, end);
  }

  /// Get expenses for a specific month
  Future<List<Expense>> getExpensesForMonth(int year, int month) async {
    return _repository.getExpensesForMonth(year, month);
  }

  /// Get monthly aggregate totals (1..12) for [year] via a single query
  Future<Map<int, double>> getMonthlyTotalsForYear(int year) async {
    return _repository.getMonthlyTotalsForYear(year);
  }

  /// Get total expenses for date range
  Future<double> getTotalExpenses(DateTime start, DateTime end) async {
    return _repository.getTotalExpenses(start, end);
  }

  /// Get expenses grouped by category
  Future<Map<Category, double>> getExpensesByCategories(
    DateTime start,
    DateTime end,
  ) async {
    return _repository.getExpensesByCategories(start, end);
  }

  /// Spent per category id in [year]/[month], summed by the database.
  Future<Map<String, double>> getCategoryTotalsForMonth(
    int year,
    int month,
  ) {
    return _repository.getCategoryTotals(
      DateTime(year, month, 1),
      DateTime(year, month + 1, 0, 23, 59, 59),
    );
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ── Smart notification helpers ──────────────────────────────────────

  /// Check if the expense's category exceeds its budget limit for the month
  /// and fire a one-time local notification if so.
  Future<void> _checkBudgetExceeded(Category category, DateTime date) async {
    final prefs = appPreferences;
    if (prefs == null || !prefs.budgetAlertEnabled) return;

    try {
      final budgetRepo = BudgetRepository();
      final limits = await budgetRepo.limitsForMonth(date.year, date.month);
      final limit = limits[category.id];
      if (limit == null || limit <= 0) return;

      final start = DateTime(date.year, date.month, 1);
      final end = DateTime(date.year, date.month + 1, 0, 23, 59, 59);
      final spent = await _repository.getTotalForCategory(
        category.id,
        start,
        end,
      );

      if (spent > limit) {
        final prefix = AppCurrencyFormat(prefs.currencyCode).prefix;
        await LocalNotificationService.instance.showBudgetExceededAlert(
          categoryName: category.name,
          spent: spent,
          limit: limit,
          currencyPrefix: prefix,
        );
      }
    } catch (e) {
      debugPrint('[ExpenseProvider] budget check failed: $e');
    }
  }

  /// Reschedule the inactivity reminder so it doesn't fire while user is active.
  void _resetInactivityReminder() {
    final prefs = appPreferences;
    if (prefs == null || !prefs.inactivityReminderEnabled) return;

    // Re-scheduling all from prefs resets the daily inactivity notification.
    LocalNotificationService.instance.rescheduleAllFromPrefs(prefs);
  }
}
