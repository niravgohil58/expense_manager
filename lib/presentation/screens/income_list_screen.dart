import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/ads/ads_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/design_constants.dart';
import '../../core/constants/text_styles.dart';
import '../../core/localization/l10n_helpers.dart';
import '../../data/models/income_model.dart';
import '../../data/query/income_filters.dart';
import '../../l10n/app_localizations.dart';
import '../providers/account_provider.dart';
import '../providers/income_provider.dart';
import '../widgets/ads/native_ad_list_tile.dart';
import '../widgets/drawer_host.dart';
import '../widgets/list_filters/income_filters_sheet.dart';
import '../widgets/list_filters/income_list_cards.dart';
import '../widgets/load_more_footer.dart';


/// Income list with search, filters, and sort (Phase D).
class IncomeListScreen extends StatefulWidget {
  const IncomeListScreen({super.key});

  @override
  State<IncomeListScreen> createState() => _IncomeListScreenState();
}

class _IncomeListScreenState extends State<IncomeListScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final income = context.read<IncomeProvider>();
      await Future.wait([
        income.loadIncomes(),
        context.read<AccountProvider>().loadAccounts(showLoading: false),
      ]);
      if (!mounted) return;
      final q = income.incomeFilters.searchQuery;
      if (q != null && q.isNotEmpty) {
        _searchController.text = q;
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value, IncomeProvider incomeProvider) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final t = value.trim();
      if (t.isEmpty) {
        incomeProvider.setIncomeFilters(
          incomeProvider.incomeFilters.copyWith(clearSearch: true),
        );
      } else {
        incomeProvider.setIncomeFilters(
          incomeProvider.incomeFilters.copyWith(searchQuery: t),
        );
      }
    });
  }

  Future<void> _showFiltersSheet(BuildContext context) async {
    final provider = context.read<IncomeProvider>();
    final result = await showIncomeFiltersSheet(context);
    if (result == null || !mounted) return;
    if (result.clearAll) {
      _searchController.clear();
      await provider.clearIncomeFilters();
    } else {
      await provider.setIncomeFilters(result.filters!);
    }
  }

  Future<bool?> _confirmDeleteIncome(
    BuildContext context,
    Income income,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.listDeleteIncomeTitle),
        content: Text(
          AppLocalizations.of(context)!.listDeleteIncomeConfirmDetail(getCategoryNameFromString(context, income.category)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context)!.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(AppLocalizations.of(context)!.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return false;

    final provider = context.read<IncomeProvider>();
    final ok = await provider.deleteIncome(income.id);
    if (!context.mounted) return false;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.error ?? AppLocalizations.of(context)!.listIncomeDeleteFailed),
          backgroundColor: AppColors.error,
        ),
      );
    }
    return ok;
  }

  Future<void> _refreshIncomeList(BuildContext context) async {
    final accounts = context.read<AccountProvider>();
    final incomes = context.read<IncomeProvider>();
    await accounts.loadAccounts(showLoading: false);
    await incomes.loadIncomes(showLoading: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        leading: DrawerHost.menuButton(context),
        title: Text(AppLocalizations.of(context)!.titleIncomes),
        backgroundColor: AppColors.success,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context)!.listFilters,
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFiltersSheet(context),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Consumer2<IncomeProvider, AdsController>(
        builder: (context, provider, ads, _) {
          if (provider.isLoading && provider.incomesForList.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final list = provider.incomesForList;
          final hasFilters = provider.incomeFilters.hasActiveFilters;

          final insertAfter = ads.nativeInsertAfterItems;
          final insertNative =
              ads.snapshot.showNative && list.length > insertAfter;
          final nativeSlotIndex = insertNative ? insertAfter : -1;
          final extraItems = insertNative ? 1 : 0;
          final footerIndex = list.length + extraItems;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: AppLocalizations.of(context)!.listSearchHint,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              provider.setIncomeFilters(
                                provider.incomeFilters.copyWith(
                                  clearSearch: true,
                                ),
                              );
                              setState(() {});
                            },
                          ),
                  ),
                  onChanged: (v) {
                    setState(() {});
                    _onSearchChanged(v, provider);
                  },
                  onSubmitted: (v) => _onSearchChanged(v, provider),
                  textInputAction: TextInputAction.search,
                ),
              ),
              if (hasFilters || _searchController.text.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () async {
                        _searchController.clear();
                        await provider.clearIncomeFilters();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear_all, size: 18),
                      label: Text(AppLocalizations.of(context)!.listClearFilters),
                    ),
                  ),
                ),
              if (hasFilters)
                Padding(
                  padding: const EdgeInsets.only(
                    left: 16,
                    right: 16,
                    bottom: 8,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Chip(
                          label: Text(
                            _filterSummary(context, provider.incomeFilters),
                            style: AppTextStyles.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => _refreshIncomeList(context),
                  child: list.isEmpty
                      ? LayoutBuilder(
                          builder: (context, constraints) {
                            return SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: _buildEmptyState(
                                  context,
                                  provider,
                                  hasFilters,
                                ),
                              ),
                            );
                          },
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: DesignConstants.screenPadding.copyWith(
                            top: 0,
                          ),
                          itemCount:
                              footerIndex + (provider.hasMoreIncomes ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == footerIndex) {
                              return LoadMoreFooter(
                                key: ValueKey<int>(list.length),
                                onVisible: () =>
                                    unawaited(provider.loadMoreIncomes()),
                              );
                            }
                            if (insertNative && index == nativeSlotIndex) {
                              return const NativeAdListTile();
                            }
                            final dataIndex =
                                insertNative && index > nativeSlotIndex
                                    ? index - 1
                                    : index;
                            final income = list[dataIndex];
                            return Dismissible(
                              key: ValueKey<String>('inc_${income.id}'),
                              direction: DismissDirection.endToStart,
                              background: const IncomeSwipeDeleteBackground(
                                alignment: Alignment.centerRight,
                              ),
                              confirmDismiss: (_) =>
                                  _confirmDeleteIncome(context, income),
                              child: IncomeCard(income: income),
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/add-income'),
        backgroundColor: AppColors.success,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  String _filterSummary(BuildContext context, IncomeFilters f) {
    final parts = <String>[];
    final q = f.searchQuery?.trim();
    if (q != null && q.isNotEmpty) {
      final short = q.length > 28 ? '${q.substring(0, 25)}…' : q;
      parts.add('“$short”');
    }
    if (f.startDate != null || f.endDate != null) {
      final a = f.startDate != null
          ? DateFormat('dd/MM').format(f.startDate!)
          : '…';
      final b = f.endDate != null
          ? DateFormat('dd/MM').format(f.endDate!)
          : '…';
      parts.add(AppLocalizations.of(context)!.listDatesRangeSummary(a, b));
    }
    if (f.categoryLabel != null && f.categoryLabel!.trim().isNotEmpty) {
      parts.add(getCategoryNameFromString(context, f.categoryLabel!.trim()));
    }
    if (f.accountId != null) parts.add(AppLocalizations.of(context)!.listAccountLabel);
    parts.add(_sortLabel(context, f.sort));
    return parts.join(' · ');
  }

  String _sortLabel(BuildContext context, IncomeSort s) {
    final l10n = AppLocalizations.of(context)!;
    switch (s) {
      case IncomeSort.dateNewestFirst:
        return l10n.listSortNewest;
      case IncomeSort.dateOldestFirst:
        return l10n.listSortOldest;
      case IncomeSort.amountHighFirst:
        return l10n.listSortHigh;
      case IncomeSort.amountLowFirst:
        return l10n.listSortLow;
    }
  }

  Widget _buildEmptyState(
    BuildContext context,
    IncomeProvider provider,
    bool hasFilters,
  ) {
    if (!provider.hasAnyIncomes) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.savings_outlined, size: 64, color: AppColors.textHint),
            const SizedBox(height: DesignConstants.spacingMd),
            Text(
              AppLocalizations.of(context)!.listNoIncomesYet,
              style: AppTextStyles.bodyLarge.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: DesignConstants.spacingXs),
            Text(AppLocalizations.of(context)!.listTapToRecordIncome, style: AppTextStyles.bodySmall),
          ],
        ),
      );
    }

    return Center(
      child: Padding(
        padding: DesignConstants.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 56, color: AppColors.textHint),
            const SizedBox(height: DesignConstants.spacingMd),
            Text(
              hasFilters
                  ? AppLocalizations.of(context)!.listNoIncomeMatches
                  : AppLocalizations.of(context)!.listNoIncomeToShow,
              style: AppTextStyles.bodyLarge.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignConstants.spacingMd),
            FilledButton(
              onPressed: () async {
                _searchController.clear();
                await provider.clearIncomeFilters();
                setState(() {});
              },
              child: Text(AppLocalizations.of(context)!.listClearFilters),
            ),
          ],
        ),
      ),
    );
  }
}

