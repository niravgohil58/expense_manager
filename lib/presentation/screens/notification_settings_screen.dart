import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/design_constants.dart';
import '../../core/constants/text_styles.dart';
import '../../core/notifications/local_notification_service.dart';
import '../../core/preferences/app_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/notification_permission_dialog.dart';
import '../widgets/notification_settings/notification_widgets.dart';


/// Dedicated screen for managing all notification preferences.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  late AppPreferences _prefs;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _prefs = context.read<AppPreferences>();
  }

  Future<void> _reschedule() async {
    await LocalNotificationService.instance.rescheduleAllFromPrefs(_prefs);
  }

  Future<bool> _ensurePermission() async {
    final isGranted = await Permission.notification.isGranted;
    if (isGranted) return true;

    if (!mounted) return false;

    final allowed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) => const NotificationPermissionDialog(),
    );

    if (allowed == true) {
      final status = await Permission.notification.request();
      if (status.isGranted) {
        return true;
      } else {
        if (mounted) {
          await showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              title: Text(AppLocalizations.of(context)!.notifPermissionTitle),
              content: Text(AppLocalizations.of(context)!.notifPermissionBody),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.of(context)!.commonCancel),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    openAppSettings();
                  },
                  child: Text(AppLocalizations.of(context)!.notifOpenSettings),
                ),
              ],
            ),
          );
        }
      }
    }
    
    return false;
  }

  Future<void> _pickTime({
    required int currentHour,
    required int currentMinute,
    required Future<void> Function(int hour, int minute) onPicked,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: currentHour, minute: currentMinute),
    );
    if (picked == null || !mounted) return;
    await onPicked(picked.hour, picked.minute);
    await _reschedule();
    setState(() {});
  }

  static String _timeLabel(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final notifications = LocalNotificationService.instance;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.titleNotificationSettings),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: !notifications.isSupportedMobile
          ? Center(
              child: Padding(
                padding: DesignConstants.screenPadding,
                child: Text(
                  AppLocalizations.of(context)!.notifUnavailable,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: DesignConstants.screenPadding,
              children: [
                // ── Daily Reminders ──────────────────────────────
                SectionHeader(
                  icon: Icons.wb_sunny_rounded,
                  title: AppLocalizations.of(context)!.notifSectionDaily,
                  color: AppColors.accent,
                ),
                const SizedBox(height: DesignConstants.spacingSm),
                _buildDailySection(scheme),
                const SizedBox(height: DesignConstants.spacingLg),

                // ── Monthly ─────────────────────────────────────
                SectionHeader(
                  icon: Icons.calendar_month_rounded,
                  title: AppLocalizations.of(context)!.frequencyMonthly,
                  color: AppColors.primary,
                ),
                const SizedBox(height: DesignConstants.spacingSm),
                _buildMonthlySection(scheme),
                const SizedBox(height: DesignConstants.spacingLg),

                // ── Weekly ──────────────────────────────────────
                SectionHeader(
                  icon: Icons.view_week_rounded,
                  title: AppLocalizations.of(context)!.frequencyWeekly,
                  color: AppColors.success,
                ),
                const SizedBox(height: DesignConstants.spacingSm),
                _buildWeeklySection(scheme),
                const SizedBox(height: DesignConstants.spacingLg),

                // ── Smart Alerts ────────────────────────────────
                SectionHeader(
                  icon: Icons.psychology_rounded,
                  title: AppLocalizations.of(context)!.notifSectionSmart,
                  color: AppColors.expense,
                ),
                const SizedBox(height: DesignConstants.spacingSm),
                _buildSmartSection(scheme),
                const SizedBox(height: DesignConstants.spacingXl),
              ],
            ),
      ),
    );
  }

  // ── Daily Section ────────────────────────────────────────────────────

  Widget _buildDailySection(ColorScheme scheme) {
    return NotificationCard(
      children: [
        NotificationToggle(
          icon: Icons.wb_sunny_outlined,
          title: AppLocalizations.of(context)!.notifMorningTitle,
          subtitle: AppLocalizations.of(context)!.notifMorningSubtitle,
          value: _prefs.morningReminderEnabled,
          timeLabel: _timeLabel(
              _prefs.morningReminderHour, _prefs.morningReminderMinute),
          onChanged: (v) async {
            if (v && !await _ensurePermission()) return;
            await _prefs.setMorningReminderEnabled(v);
            await _reschedule();
            setState(() {});
          },
          onTimeTap: () => _pickTime(
            currentHour: _prefs.morningReminderHour,
            currentMinute: _prefs.morningReminderMinute,
            onPicked: (h, m) async {
              await _prefs.setMorningReminderHour(h);
              await _prefs.setMorningReminderMinute(m);
            },
          ),
        ),
        const Divider(height: 1),
        NotificationToggle(
          icon: Icons.nightlight_round,
          title: AppLocalizations.of(context)!.notifNightTitle,
          subtitle: AppLocalizations.of(context)!.notifNightSubtitle,
          value: _prefs.nightReminderEnabled,
          timeLabel: _timeLabel(
              _prefs.nightReminderHour, _prefs.nightReminderMinute),
          onChanged: (v) async {
            if (v && !await _ensurePermission()) return;
            await _prefs.setNightReminderEnabled(v);
            await _reschedule();
            setState(() {});
          },
          onTimeTap: () => _pickTime(
            currentHour: _prefs.nightReminderHour,
            currentMinute: _prefs.nightReminderMinute,
            onPicked: (h, m) async {
              await _prefs.setNightReminderHour(h);
              await _prefs.setNightReminderMinute(m);
            },
          ),
        ),
      ],
    );
  }

  // ── Monthly Section ──────────────────────────────────────────────────

  Widget _buildMonthlySection(ColorScheme scheme) {
    return NotificationCard(
      children: [
        NotificationToggle(
          icon: Icons.account_balance_wallet_outlined,
          title: AppLocalizations.of(context)!.notifIncomeTitle,
          subtitle: AppLocalizations.of(context)!.notifIncomeSubtitle,
          value: _prefs.monthlyIncomeReminderEnabled,
          timeLabel: _timeLabel(_prefs.monthlyIncomeReminderHour,
              _prefs.monthlyIncomeReminderMinute),
          onChanged: (v) async {
            if (v && !await _ensurePermission()) return;
            await _prefs.setMonthlyIncomeReminderEnabled(v);
            await _reschedule();
            setState(() {});
          },
          onTimeTap: () => _pickTime(
            currentHour: _prefs.monthlyIncomeReminderHour,
            currentMinute: _prefs.monthlyIncomeReminderMinute,
            onPicked: (h, m) async {
              await _prefs.setMonthlyIncomeReminderHour(h);
              await _prefs.setMonthlyIncomeReminderMinute(m);
            },
          ),
        ),
        const Divider(height: 1),
        NotificationToggle(
          icon: Icons.pie_chart_outline_rounded,
          title: AppLocalizations.of(context)!.notifReportTitle,
          subtitle: AppLocalizations.of(context)!.notifReportSubtitle(
              _prefs.monthlyReportReminderDay),
          value: _prefs.monthlyReportReminderEnabled,
          timeLabel: _timeLabel(_prefs.monthlyReportReminderHour,
              _prefs.monthlyReportReminderMinute),
          onChanged: (v) async {
            if (v && !await _ensurePermission()) return;
            await _prefs.setMonthlyReportReminderEnabled(v);
            await _reschedule();
            setState(() {});
          },
          onTimeTap: () => _pickTime(
            currentHour: _prefs.monthlyReportReminderHour,
            currentMinute: _prefs.monthlyReportReminderMinute,
            onPicked: (h, m) async {
              await _prefs.setMonthlyReportReminderHour(h);
              await _prefs.setMonthlyReportReminderMinute(m);
            },
          ),
        ),
      ],
    );
  }

  // ── Weekly Section ───────────────────────────────────────────────────

  Widget _buildWeeklySection(ColorScheme scheme) {
    return NotificationCard(
      children: [
        NotificationToggle(
          icon: Icons.summarize_outlined,
          title: AppLocalizations.of(context)!.notifWeeklyTitle,
          subtitle: AppLocalizations.of(context)!.notifWeeklySubtitle,
          value: _prefs.weeklySummaryReminderEnabled,
          timeLabel: _timeLabel(_prefs.weeklySummaryReminderHour,
              _prefs.weeklySummaryReminderMinute),
          weekday: _prefs.weeklySummaryReminderWeekday,
          onChanged: (v) async {
            if (v && !await _ensurePermission()) return;
            await _prefs.setWeeklySummaryReminderEnabled(v);
            await _reschedule();
            setState(() {});
          },
          onTimeTap: () => _pickTime(
            currentHour: _prefs.weeklySummaryReminderHour,
            currentMinute: _prefs.weeklySummaryReminderMinute,
            onPicked: (h, m) async {
              await _prefs.setWeeklySummaryReminderHour(h);
              await _prefs.setWeeklySummaryReminderMinute(m);
            },
          ),
          onWeekdayChanged: (wd) async {
            await _prefs.setWeeklySummaryReminderWeekday(wd);
            await _reschedule();
            setState(() {});
          },
        ),
        const Divider(height: 1),
        NotificationToggle(
          icon: Icons.repeat_rounded,
          title: AppLocalizations.of(context)!.notifRecurringTitle,
          subtitle: AppLocalizations.of(context)!.notifRecurringSubtitle,
          value: _prefs.recurringReminderEnabled,
          timeLabel: _timeLabel(_prefs.recurringReminderHour,
              _prefs.recurringReminderMinute),
          weekday: _prefs.recurringReminderWeekday,
          onChanged: (v) async {
            if (v && !await _ensurePermission()) return;
            await _prefs.setRecurringReminderEnabled(v);
            await _reschedule();
            setState(() {});
          },
          onTimeTap: () => _pickTime(
            currentHour: _prefs.recurringReminderHour,
            currentMinute: _prefs.recurringReminderMinute,
            onPicked: (h, m) async {
              await _prefs.setRecurringReminderHour(h);
              await _prefs.setRecurringReminderMinute(m);
            },
          ),
          onWeekdayChanged: (wd) async {
            await _prefs.setRecurringReminderWeekday(wd);
            await _reschedule();
            setState(() {});
          },
        ),
        const Divider(height: 1),
        NotificationToggle(
          icon: Icons.backup_outlined,
          title: AppLocalizations.of(context)!.notifBackupTitle,
          subtitle: AppLocalizations.of(context)!.notifBackupSubtitle,
          value: _prefs.backupReminderEnabled,
          timeLabel: _timeLabel(
              _prefs.backupReminderHour, _prefs.backupReminderMinute),
          weekday: _prefs.backupReminderWeekday,
          onChanged: (v) async {
            if (v && !await _ensurePermission()) return;
            await _prefs.setBackupReminderEnabled(v);
            await _reschedule();
            setState(() {});
          },
          onTimeTap: () => _pickTime(
            currentHour: _prefs.backupReminderHour,
            currentMinute: _prefs.backupReminderMinute,
            onPicked: (h, m) async {
              await _prefs.setBackupReminderHour(h);
              await _prefs.setBackupReminderMinute(m);
            },
          ),
          onWeekdayChanged: (wd) async {
            await _prefs.setBackupReminderWeekday(wd);
            await _reschedule();
            setState(() {});
          },
        ),
      ],
    );
  }

  // ── Smart Alerts Section ─────────────────────────────────────────────

  Widget _buildSmartSection(ColorScheme scheme) {
    return NotificationCard(
      children: [
        NotificationToggle(
          icon: Icons.handshake_outlined,
          title: AppLocalizations.of(context)!.notifIouTitle,
          subtitle: AppLocalizations.of(context)!.notifIouSubtitle,
          value: _prefs.iouReminderEnabled,
          timeLabel: _timeLabel(
              _prefs.iouReminderHour, _prefs.iouReminderMinute),
          weekday: _prefs.iouReminderWeekday,
          onChanged: (v) async {
            if (v && !await _ensurePermission()) return;
            await _prefs.setIouReminderEnabled(v);
            await _reschedule();
            setState(() {});
          },
          onTimeTap: () => _pickTime(
            currentHour: _prefs.iouReminderHour,
            currentMinute: _prefs.iouReminderMinute,
            onPicked: (h, m) async {
              await _prefs.setIouReminderHour(h);
              await _prefs.setIouReminderMinute(m);
            },
          ),
          onWeekdayChanged: (wd) async {
            await _prefs.setIouReminderWeekday(wd);
            await _reschedule();
            setState(() {});
          },
        ),
        const Divider(height: 1),
        NotificationToggle(
          icon: Icons.warning_amber_rounded,
          title: AppLocalizations.of(context)!.notifBudgetTitle,
          subtitle: AppLocalizations.of(context)!.notifBudgetSubtitle,
          value: _prefs.budgetAlertEnabled,
          onChanged: (v) async {
            await _prefs.setBudgetAlertEnabled(v);
            setState(() {});
          },
        ),
        const Divider(height: 1),
        NotificationToggle(
          icon: Icons.edit_notifications_outlined,
          title: AppLocalizations.of(context)!.notifInactivityTitle,
          subtitle: AppLocalizations.of(context)!.notifInactivitySubtitle,
          value: _prefs.inactivityReminderEnabled,
          onChanged: (v) async {
            if (v && !await _ensurePermission()) return;
            await _prefs.setInactivityReminderEnabled(v);
            await _reschedule();
            setState(() {});
          },
        ),
      ],
    );
  }
}

// ── Reusable Widgets ───────────────────────────────────────────────────
