import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/design_constants.dart';
import '../../../core/constants/text_styles.dart';
import '../../../core/formatting/app_currency.dart';
import '../../../core/localization/l10n_helpers.dart';
import '../../../data/models/expense_model.dart';
import '../../providers/settings_provider.dart';

class SwipeDeleteBackground extends StatelessWidget {
  const SwipeDeleteBackground({super.key, required this.alignment});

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

class ExpenseCard extends StatelessWidget {
  final Expense expense;

  const ExpenseCard({super.key, required this.expense});

  @override
  Widget build(BuildContext context) {
    final currencyCode = context.watch<SettingsProvider>().currencyCode;
    final formatter = AppCurrencyFormat(currencyCode).formatter();

    final dateFormatter = DateFormat('dd MMM yyyy');

    return InkWell(
      onTap: () {
        context.push('/add-expense', extra: expense);
      },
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
                color: expense.category.color.withValues(alpha: 0.1),
                borderRadius: DesignConstants.borderRadiusSm,
              ),
              child: Icon(expense.category.icon, color: expense.category.color),
            ),
            const SizedBox(width: DesignConstants.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    getCategoryName(context, expense.category),
                    style: AppTextStyles.labelMedium,
                  ),
                  Text(
                    dateFormatter.format(expense.date),
                    style: AppTextStyles.caption,
                  ),
                  if (expense.note != null && expense.note!.isNotEmpty)
                    Text(
                      expense.note!,
                      style: AppTextStyles.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            Text(
              '- ${formatter.format(expense.amount)}',
              style: AppTextStyles.amountSmall.copyWith(
                color: AppColors.expense,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
