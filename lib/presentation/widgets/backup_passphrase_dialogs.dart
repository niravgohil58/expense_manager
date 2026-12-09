import 'package:flutter/material.dart';

import '../../data/backup/backup_crypto.dart';
import '../../l10n/app_localizations.dart';

/// What the user chose when asked how to save a backup.
sealed class BackupExportChoice {
  const BackupExportChoice();
}

/// Save an encrypted backup protected by [passphrase].
final class ExportEncrypted extends BackupExportChoice {
  const ExportEncrypted(this.passphrase);
  final String passphrase;
}

/// Save a plain, unencrypted backup.
final class ExportPlain extends BackupExportChoice {
  const ExportPlain();
}

/// Asks whether to encrypt a new backup and, if so, for a passphrase.
///
/// Returns null when the user cancels, so nothing is saved.
Future<BackupExportChoice?> showExportPassphraseDialog(BuildContext context) {
  return showDialog<BackupExportChoice>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _ExportPassphraseDialog(),
  );
}

/// Asks for the passphrase of an encrypted backup being restored.
///
/// Set [wrong] to show that the previous attempt failed. Returns null when
/// the user cancels.
Future<String?> showEnterPassphraseDialog(
  BuildContext context, {
  bool wrong = false,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _EnterPassphraseDialog(wrong: wrong),
  );
}

class _ExportPassphraseDialog extends StatefulWidget {
  const _ExportPassphraseDialog();

  @override
  State<_ExportPassphraseDialog> createState() =>
      _ExportPassphraseDialogState();
}

class _ExportPassphraseDialogState extends State<_ExportPassphraseDialog> {
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit(AppLocalizations l10n) {
    final pass = _pass.text;
    String? error;
    if (pass.length < kMinBackupPassphraseLength) {
      error = l10n.backupPassphraseTooShort(kMinBackupPassphraseLength);
    } else if (pass != _confirm.text) {
      error = l10n.backupPassphraseMismatch;
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, ExportEncrypted(pass));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.backupEncryptTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.backupEncryptBody),
            const SizedBox(height: 16),
            TextField(
              controller: _pass,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l10n.backupPassphraseLabel,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _confirm,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l10n.backupPassphraseConfirmLabel,
                errorText: _error,
                errorMaxLines: 3,
              ),
              onSubmitted: (_) => _submit(l10n),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, const ExportPlain()),
          child: Text(l10n.backupSaveUnencrypted),
        ),
        FilledButton(
          onPressed: () => _submit(l10n),
          child: Text(l10n.backupEncryptAction),
        ),
      ],
    );
  }
}

class _EnterPassphraseDialog extends StatefulWidget {
  const _EnterPassphraseDialog({required this.wrong});

  final bool wrong;

  @override
  State<_EnterPassphraseDialog> createState() => _EnterPassphraseDialogState();
}

class _EnterPassphraseDialogState extends State<_EnterPassphraseDialog> {
  final _pass = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  void _submit() {
    if (_pass.text.isEmpty) return;
    Navigator.pop(context, _pass.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.backupEnterPassphraseTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.backupEnterPassphraseBody),
            const SizedBox(height: 16),
            TextField(
              controller: _pass,
              obscureText: _obscure,
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l10n.backupPassphraseLabel,
                errorText: widget.wrong ? l10n.backupWrongPassphrase : null,
                errorMaxLines: 3,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.backupDecryptAction)),
      ],
    );
  }
}
