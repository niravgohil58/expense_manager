import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/design_constants.dart';
import '../../../core/constants/text_styles.dart';
import '../../../core/formatting/app_currency.dart';
import '../../../core/localization/l10n_helpers.dart';
import '../../../data/models/income_model.dart';
import '../../providers/account_provider.dart';
import '../../providers/settings_provider.dart';

class IncomeSwipeDeleteBackground extends StatelessWidget {
  const IncomeSwipeDeleteBackground({super.key, required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: DesignConstants.spacingSm),
      decoration: const BoxDecoration(
        color: AppColors.error,
        borderRadius: DesignConstants.borderRadiusMd,
      ),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: const Icon(Icons.delete_outline, color: Colors.white),
    );
  }
}

class IncomeCard extends StatelessWidget {
  final Income income;

  const IncomeCard({super.key, required this.income});

  String? _accountName(AccountProvider accounts) {
    for (final a in accounts.accounts) {
      if (a.id == income.accountId) return a.name;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final currencyCode = context.watch<SettingsProvider>().currencyCode;
    final formatter = AppCurrencyFormat(currencyCode).formatter();
    final dateFormatter = DateFormat('dd MMM yyyy');

    return Consumer<AccountProvider>(
      builder: (context, accounts, _) {
        final accountLabel = _accountName(accounts) ?? income.accountId;

        return InkWell(
          onTap: () => context.push('/add-income', extra: income),
          borderRadius: DesignConstants.borderRadiusMd,
          child: Container(
            margin: const EdgeInsets.only(bottom: DesignConstants.spacingSm),
            padding: DesignConstants.paddingMd,
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: DesignConstants.borderRadiusMd,
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: DesignConstants.paddingSm,
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    borderRadius: DesignConstants.borderRadiusSm,
                  ),
                  child: const Icon(
                    Icons.trending_up,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: DesignConstants.spacingMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        getCategoryNameFromString(context, income.category),
                        style: AppTextStyles.labelMedium,
                      ),
                      Text(
                        dateFormatter.format(income.date),
                        style: AppTextStyles.caption,
                      ),
                      Text(
                        accountLabel,
                        style: AppTextStyles.caption.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (income.note != null && income.note!.isNotEmpty)
                        Text(
                          income.note!,
                          style: AppTextStyles.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                Text(
                  '+ ${formatter.format(income.amount)}',
                  style: AppTextStyles.amountSmall.copyWith(
                    color: AppColors.income,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
