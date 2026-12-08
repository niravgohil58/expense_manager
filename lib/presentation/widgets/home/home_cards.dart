import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/design_constants.dart';
import '../../../core/constants/text_styles.dart';
import '../../../core/formatting/app_currency.dart';
import '../../../core/localization/l10n_helpers.dart';
import '../../../data/models/account_model.dart';

class AccountCard extends StatelessWidget {
  final Account account;
  final String currencyCode;
  final Function(Account) onTap;

  const AccountCard({
    super.key,
    required this.account,
    required this.currencyCode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final formatter = AppCurrencyFormat(currencyCode).formatter();

    final isCash = account.type == AccountType.cash;
    final color = isCash ? AppColors.cash : AppColors.bank;
    final icon = isCash ? Icons.wallet : Icons.account_balance;

    return InkWell(
      onTap: () => onTap(account),
      borderRadius: DesignConstants.borderRadiusMd,
      child: Container(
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
                color: color.withValues(alpha: 0.1),
                borderRadius: DesignConstants.borderRadiusSm,
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: DesignConstants.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(account.name, style: AppTextStyles.labelMedium),
                  Text(
                    getAccountTypeDisplayName(context, account.type),
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            Text(
              formatter.format(account.balance),
              style: AppTextStyles.amountSmall.copyWith(
                color: account.balance >= 0
                    ? AppColors.income
                    : AppColors.expense,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const QuickActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: DesignConstants.borderRadiusMd,
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: DesignConstants.spacingSm,
          horizontal: DesignConstants.spacingXxs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: DesignConstants.borderRadiusMd,
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: DesignConstants.iconSizeLg),
            const SizedBox(height: DesignConstants.spacingXs),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(color: color),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
