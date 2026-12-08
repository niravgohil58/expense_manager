import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/text_styles.dart';
import '../../../core/localization/l10n_helpers.dart';
import '../../../data/query/expense_filters.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/account_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/expense_provider.dart';
import 'filter_sheet_common.dart';

String? _dropdownCategoryValue(String? id, CategoryProvider categoryProvider) {
  if (id == null) return null;
  final ok = categoryProvider.categories.any((c) => c.id == id);
  return ok ? id : null;
}

String? _dropdownAccountValue(String? id, AccountProvider accountProvider) {
  if (id == null) return null;
  final ok = accountProvider.accounts.any((a) => a.id == id);
  return ok ? id : null;
}

/// Bottom sheet for the expense list filters; returns null if dismissed.
Future<FilterSheetResult<ExpenseFilters>?> showExpenseFiltersSheet(
  BuildContext context,
) async {
  final expenseProvider = context.read<ExpenseProvider>();
  final categoryProvider = context.read<CategoryProvider>();
  final accountProvider = context.read<AccountProvider>();

  ExpenseFilters draft = expenseProvider.expenseFilters;

  return showModalBottomSheet<FilterSheetResult<ExpenseFilters>>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppLocalizations.of(context)!.listFilters,
                        style: AppTextStyles.heading4,
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppLocalizations.of(context)!.listDateRange,
                    style: AppTextStyles.labelMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(AppLocalizations.of(context)!.listAllDates),
                        selected:
                            draft.startDate == null && draft.endDate == null,
                        onSelected: (_) {
                          setModalState(() {
                            draft = draft.copyWith(
                              clearStartDate: true,
                              clearEndDate: true,
                            );
                          });
                        },
                      ),
                      ChoiceChip(
                        label: Text(
                          AppLocalizations.of(context)!.listThisMonth,
                        ),
                        selected: isThisMonthRange(
                          draft.startDate,
                          draft.endDate,
                        ),
                        onSelected: (_) {
                          setModalState(() {
                            final now = DateTime.now();
                            draft = draft.copyWith(
                              startDate: DateTime(now.year, now.month, 1),
                              endDate: DateTime(
                                now.year,
                                now.month + 1,
                                0,
                                23,
                                59,
                                59,
                              ),
                            );
                          });
                        },
                      ),
                      ChoiceChip(
                        label: Text(
                          AppLocalizations.of(context)!.listLast30Days,
                        ),
                        selected: isLast30DaysRange(
                          draft.startDate,
                          draft.endDate,
                        ),
                        onSelected: (_) {
                          setModalState(() {
                            final end = DateTime.now();
                            final start = end.subtract(
                              const Duration(days: 30),
                            );
                            draft = draft.copyWith(
                              startDate: DateTime(
                                start.year,
                                start.month,
                                start.day,
                              ),
                              endDate: DateTime(
                                end.year,
                                end.month,
                                end.day,
                                23,
                                59,
                                59,
                              ),
                            );
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_today, size: 18),
                          label: Text(
                            draft.startDate == null
                                ? AppLocalizations.of(context)!.listFrom
                                : DateFormat(
                                    'dd MMM yyyy',
                                  ).format(draft.startDate!),
                          ),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: draft.startDate ?? DateTime.now(),
                              firstDate: DateTime(2000),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              setModalState(() {
                                draft = draft.copyWith(startDate: picked);
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.event, size: 18),
                          label: Text(
                            draft.endDate == null
                                ? AppLocalizations.of(context)!.listTo
                                : DateFormat(
                                    'dd MMM yyyy',
                                  ).format(draft.endDate!),
                          ),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: draft.endDate ?? DateTime.now(),
                              firstDate: DateTime(2000),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              setModalState(() {
                                draft = draft.copyWith(
                                  endDate: DateTime(
                                    picked.year,
                                    picked.month,
                                    picked.day,
                                    23,
                                    59,
                                    59,
                                  ),
                                );
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  InputDecorator(
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!.formCategory,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        isExpanded: true,
                        value: _dropdownCategoryValue(
                          draft.categoryId,
                          categoryProvider,
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              AppLocalizations.of(context)!.listAllCategories,
                            ),
                          ),
                          ...categoryProvider.categories.map(
                            (c) => DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text(getCategoryName(context, c)),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          setModalState(() {
                            draft = draft.copyWith(
                              categoryId: v,
                              clearCategory: v == null,
                            );
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  InputDecorator(
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!.listAccountLabel,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        isExpanded: true,
                        value: _dropdownAccountValue(
                          draft.accountId,
                          accountProvider,
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              AppLocalizations.of(context)!.listAllAccounts,
                            ),
                          ),
                          ...accountProvider.accounts.map(
                            (a) => DropdownMenuItem<String?>(
                              value: a.id,
                              child: Text(a.name),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          setModalState(() {
                            draft = draft.copyWith(
                              accountId: v,
                              clearAccount: v == null,
                            );
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  InputDecorator(
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!.listSortLabel,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<ExpenseSort>(
                        isExpanded: true,
                        value: draft.sort,
                        items: [
                          DropdownMenuItem(
                            value: ExpenseSort.dateNewestFirst,
                            child: Text(
                              AppLocalizations.of(context)!.listSortNewest,
                            ),
                          ),
                          DropdownMenuItem(
                            value: ExpenseSort.dateOldestFirst,
                            child: Text(
                              AppLocalizations.of(context)!.listSortOldest,
                            ),
                          ),
                          DropdownMenuItem(
                            value: ExpenseSort.amountHighFirst,
                            child: Text(
                              AppLocalizations.of(context)!.listSortHigh,
                            ),
                          ),
                          DropdownMenuItem(
                            value: ExpenseSort.amountLowFirst,
                            child: Text(
                              AppLocalizations.of(context)!.listSortLow,
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setModalState(() => draft = draft.copyWith(sort: v));
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(
                            ctx,
                            const FilterSheetResult<ExpenseFilters>.clearAll(),
                          ),
                          child: Text(
                            AppLocalizations.of(context)!.listClearAll,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(
                            ctx,
                            FilterSheetResult.apply(draft),
                          ),
                          child: Text(AppLocalizations.of(context)!.listApply),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
