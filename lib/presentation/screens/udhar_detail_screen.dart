import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/design_constants.dart';
import '../../core/constants/text_styles.dart';
import '../../core/formatting/app_currency.dart';
import '../../core/localization/l10n_helpers.dart';
import '../../data/models/udhar_model.dart';
import '../../l10n/app_localizations.dart';
import '../providers/account_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/udhar_provider.dart';


/// Udhar detail screen with settlement history
class UdharDetailScreen extends StatefulWidget {
  final String udharId;

  const UdharDetailScreen({super.key, required this.udharId});

  @override
  State<UdharDetailScreen> createState() => _UdharDetailScreenState();
}

class _UdharDetailScreenState extends State<UdharDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final udhar = context.read<UdharProvider>();
      await udhar.loadUdhar(showLoading: false);
      if (!mounted) return;
      await udhar.loadSettlements(widget.udharId);
    });
  }

  Future<void> _refreshDetail() async {
    final udhar = context.read<UdharProvider>();
    final accounts = context.read<AccountProvider>();
    await udhar.loadUdhar(showLoading: false);
    await udhar.loadSettlements(widget.udharId);
    await accounts.loadAccounts(showLoading: false);
  }

  void _showSettlementDialog() {
    final udhar = context.read<UdharProvider>().getUdharById(widget.udharId);
    if (udhar == null) return;

    final amountController = TextEditingController();
    String? selectedAccountId = context
        .read<AccountProvider>()
        .accounts
        .first
        .id;

    final cc = context.read<SettingsProvider>().currencyCode;
    final pendFmt = AppCurrencyFormat(cc).formatter(decimalDigits: 0);
    final prefix = AppCurrencyFormat(cc).prefix;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.udharAddSettlement),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${AppLocalizations.of(context)!.udharPendingLabel}: ${pendFmt.format(udhar.pendingAmount)}',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: DesignConstants.spacingMd),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context)!.formAmount,
                prefixText: prefix,
                border: const OutlineInputBorder(
                  borderRadius: DesignConstants.borderRadiusMd,
                ),
              ),
            ),
            const SizedBox(height: DesignConstants.spacingMd),
            Consumer<AccountProvider>(
              builder: (context, provider, _) {
                return DropdownButtonFormField<String>(
                  initialValue: selectedAccountId,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.listAccountLabel,
                    border: const OutlineInputBorder(
                      borderRadius: DesignConstants.borderRadiusMd,
                    ),
                  ),
                  items: provider.accounts.map((account) {
                    return DropdownMenuItem(
                      value: account.id,
                      child: Text(account.name),
                    );
                  }).toList(),
                  onChanged: (value) => selectedAccountId = value,
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.commonCancel),
          ),
          ElevatedButton(
            onPressed: () async {
              if (amountController.text.isEmpty) return;
              final amount = double.tryParse(amountController.text);
              if (amount == null || amount <= 0) return;

              Navigator.pop(context);
              await context.read<UdharProvider>().addSettlement(
                udharId: widget.udharId,
                amount: amount,
                accountId: selectedAccountId!,
                date: DateTime.now(),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text(AppLocalizations.of(context)!.udharAddSettlement),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyCode = context.watch<SettingsProvider>().currencyCode;
    final formatter =
        AppCurrencyFormat(currencyCode).formatter(decimalDigits: 0);
    final dateFormatter = DateFormat('dd MMM yyyy');

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.titleIouDetails),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
        onRefresh: _refreshDetail,
        child: Consumer<UdharProvider>(
          builder: (context, provider, _) {
            final udhar = provider.getUdharById(widget.udharId);
            if (udhar == null) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                      top: MediaQuery.sizeOf(context).height * 0.25,
                    ),
                    child: Center(child: Text(AppLocalizations.of(context)!.udharIouNotFound)),
                  ),
                ],
              );
            }

            final isDena = udhar.type == UdharType.dena;
            final color = isDena ? AppColors.udharDena : AppColors.udharLena;
            final settlements = provider.getSettlements(widget.udharId);

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: DesignConstants.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Udhar Card
                  Container(
                    width: double.infinity,
                    padding: DesignConstants.paddingLg,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: DesignConstants.borderRadiusLg,
                      border: Border.all(color: color.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.2),
                                borderRadius: DesignConstants.borderRadiusMd,
                              ),
                              child: Center(
                                child: Text(
                                  udhar.personName.isEmpty
                                      ? '?'
                                      : udhar.personName
                                            .substring(0, 1)
                                            .toUpperCase(),
                                  style: AppTextStyles.heading2.copyWith(
                                    color: color,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: DesignConstants.spacingMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    udhar.personName,
                                    style: AppTextStyles.heading3,
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: DesignConstants.spacingXs,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.2),
                                      borderRadius:
                                          DesignConstants.borderRadiusXs,
                                    ),
                                    child: Text(
                                      getUdharTypeShortName(context, udhar.type),
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: DesignConstants.spacingLg),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _InfoItem(
                              label: AppLocalizations.of(context)!.udharTotalAmount,
                              value: formatter.format(udhar.amount),
                            ),
                            _InfoItem(
                              label: AppLocalizations.of(context)!.udharSettledLabel,
                              value: formatter.format(udhar.paidAmount),
                              valueColor: AppColors.success,
                            ),
                            _InfoItem(
                              label: AppLocalizations.of(context)!.udharPendingLabel,
                              value: formatter.format(udhar.pendingAmount),
                              valueColor: color,
                            ),
                          ],
                        ),
                        const SizedBox(height: DesignConstants.spacingMd),
                        Text(
                          AppLocalizations.of(context)!.udharDetailDate(dateFormatter.format(udhar.date)),
                          style: AppTextStyles.bodySmall,
                        ),
                        if (udhar.note != null && udhar.note!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(
                              top: DesignConstants.spacingXs,
                            ),
                            child: Text(
                              AppLocalizations.of(context)!.udharDetailNote(udhar.note!),
                              style: AppTextStyles.bodySmall,
                            ),
                          ),
                        // Progress Bar
                        const SizedBox(height: DesignConstants.spacingMd),
                        ClipRRect(
                          borderRadius: DesignConstants.borderRadiusSm,
                          child: LinearProgressIndicator(
                            value: udhar.amount > 0
                                ? udhar.paidAmount / udhar.amount
                                : 0,
                            backgroundColor: AppColors.border,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.success,
                            ),
                            minHeight: 8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: DesignConstants.spacingLg),

                  // Settlement History
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppLocalizations.of(context)!.udharSettlementHistory, style: AppTextStyles.heading4),
                      if (!udhar.isSettled)
                        TextButton.icon(
                          onPressed: _showSettlementDialog,
                          icon: const Icon(Icons.add),
                          label: Text(AppLocalizations.of(context)!.commonAdd),
                        ),
                    ],
                  ),
                  const SizedBox(height: DesignConstants.spacingSm),

                  if (settlements.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: DesignConstants.paddingLg,
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: DesignConstants.borderRadiusMd,
                        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                      ),
                      child: Center(
                        child: Text(
                          AppLocalizations.of(context)!.udharNoSettlementsYet,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else
                    ...settlements.map((settlement) {
                      return Container(
                        margin: const EdgeInsets.only(
                          bottom: DesignConstants.spacingSm,
                        ),
                        padding: DesignConstants.paddingMd,
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: DesignConstants.borderRadiusMd,
                          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: DesignConstants.paddingSm,
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.1),
                                borderRadius: DesignConstants.borderRadiusSm,
                              ),
                              child: const Icon(
                                Icons.check_circle,
                                color: AppColors.success,
                                size: DesignConstants.iconSizeSm,
                              ),
                            ),
                            const SizedBox(width: DesignConstants.spacingMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    formatter.format(settlement.amount),
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: AppColors.success,
                                    ),
                                  ),
                                  Text(
                                    dateFormatter.format(settlement.date),
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        ),
      ),
      ),
      floatingActionButton: Consumer<UdharProvider>(
        builder: (context, provider, _) {
          final udhar = provider.getUdharById(widget.udharId);
          if (udhar == null || udhar.isSettled) return const SizedBox();

          return FloatingActionButton.extended(
            onPressed: _showSettlementDialog,
            backgroundColor: AppColors.success,
            foregroundColor: AppColors.textOnPrimary,
            icon: const Icon(Icons.add),
            label: Text(AppLocalizations.of(context)!.udharAddSettlement),
          );
        },
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoItem({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        Text(
          value,
          style: AppTextStyles.labelMedium.copyWith(
            color: valueColor ?? Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
