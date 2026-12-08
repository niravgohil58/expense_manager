import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/design_constants.dart';
import '../../../core/constants/text_styles.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.color,
  });

  final IconData icon;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: DesignConstants.spacingSm),
        Text(title, style: AppTextStyles.heading4),
      ],
    );
  }
}

class NotificationCard extends StatelessWidget {
  const NotificationCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: DesignConstants.borderRadiusMd,
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(children: children),
    );
  }
}

class NotificationToggle extends StatelessWidget {
  const NotificationToggle({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.timeLabel,
    this.onTimeTap,
    this.weekday,
    this.onWeekdayChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? timeLabel;
  final VoidCallback? onTimeTap;
  final int? weekday;
  final ValueChanged<int>? onWeekdayChanged;

  static const List<(int weekday, String label)> _weekdays = [
    (DateTime.monday, 'Mon'),
    (DateTime.tuesday, 'Tue'),
    (DateTime.wednesday, 'Wed'),
    (DateTime.thursday, 'Thu'),
    (DateTime.friday, 'Fri'),
    (DateTime.saturday, 'Sat'),
    (DateTime.sunday, 'Sun'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DesignConstants.spacingMd,
        vertical: DesignConstants.spacingSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: scheme.onSurfaceVariant),
              const SizedBox(width: DesignConstants.spacingSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.labelLarge),
                    Text(
                      subtitle,
                      style: AppTextStyles.caption.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: AppColors.primary,
              ),
            ],
          ),
          if (value && (timeLabel != null || weekday != null))
            Padding(
              padding: const EdgeInsets.only(
                left: 34,
                top: DesignConstants.spacingXs,
              ),
              child: Row(
                children: [
                  if (weekday != null && onWeekdayChanged != null) ...[
                    DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        isDense: true,
                        value: weekday,
                        items: _weekdays
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.$1,
                                child: Text(
                                  e.$2,
                                  style: AppTextStyles.bodySmall,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) onWeekdayChanged!(v);
                        },
                      ),
                    ),
                    const SizedBox(width: DesignConstants.spacingSm),
                  ],
                  if (timeLabel != null && onTimeTap != null)
                    TextButton.icon(
                      onPressed: onTimeTap,
                      icon: const Icon(Icons.schedule, size: 16),
                      label: Text(timeLabel!),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
