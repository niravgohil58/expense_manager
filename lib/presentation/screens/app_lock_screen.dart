import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/design_constants.dart';
import '../../core/constants/text_styles.dart';
import '../../l10n/app_localizations.dart';
import '../providers/lock_provider.dart';

/// Full-screen PIN gate shown when [LockProvider.needsLockOverlay].
class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final _controller = TextEditingController();
  String? _error;
  DateTime? _lockedUntil;
  Timer? _lockoutTimer;

  @override
  void initState() {
    super.initState();
    // A lockout from before the app was closed still applies.
    final until = context.read<LockProvider>().lockedOutUntil;
    if (until != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startLockout(until);
      });
    }
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  bool get _isLockedOut => _lockedUntil != null;

  Duration get _remaining {
    final until = _lockedUntil;
    if (until == null) return Duration.zero;
    final left = until.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  /// "45s" or "4:05".
  static String _formatRemaining(Duration d) {
    final total = (d.inMilliseconds / 1000).ceil();
    if (total < 60) return '${total}s';
    final m = total ~/ 60;
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _startLockout(DateTime until) {
    _lockoutTimer?.cancel();
    _controller.clear();
    setState(() {
      _lockedUntil = until;
      _error = AppLocalizations.of(context)!
          .lockTooManyAttempts(_formatRemaining(_remaining));
    });
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_remaining > Duration.zero) {
          _error = AppLocalizations.of(context)!
              .lockTooManyAttempts(_formatRemaining(_remaining));
        } else {
          _lockedUntil = null;
          _error = null;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _submit() async {
    if (_isLockedOut) return;
    final l10n = AppLocalizations.of(context)!;
    final pin = _controller.text.trim();
    if (pin.length < 4) {
      setState(() => _error = l10n.lockEnterDigits);
      return;
    }
    final result = await context.read<LockProvider>().attemptUnlock(pin);
    if (!mounted) return;
    switch (result) {
      case PinUnlocked():
        break;
      case PinWrong(:final attemptsBeforeLockout):
        setState(() {
          _error = l10n.lockAttemptsLeft(attemptsBeforeLockout);
          _controller.clear();
        });
      case PinLockedOut(:final until):
        _startLockout(until);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Padding(
          padding: DesignConstants.screenPadding,
          child: Column(
            children: [
              const SizedBox(height: DesignConstants.spacingXl),
              const Icon(Icons.lock_outline, size: 64, color: AppColors.primary),
              const SizedBox(height: DesignConstants.spacingMd),
              Text(
                AppLocalizations.of(context)!.lockAppLocked,
                style: AppTextStyles.heading3,
              ),
              const SizedBox(height: DesignConstants.spacingSm),
              Text(
                AppLocalizations.of(context)!.lockEnterPinToContinue,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: DesignConstants.spacingLg),
              TextField(
                controller: _controller,
                enabled: !_isLockedOut,
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.pinLabel,
                  errorText: _error,
                  filled: true,
                  border: const OutlineInputBorder(
                    borderRadius: DesignConstants.borderRadiusMd,
                  ),
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: DesignConstants.spacingMd),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isLockedOut ? null : _submit,
                  child: Text(
                    _isLockedOut
                        ? AppLocalizations.of(context)!
                            .lockWait(_formatRemaining(_remaining))
                        : AppLocalizations.of(context)!.lockUnlock,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
