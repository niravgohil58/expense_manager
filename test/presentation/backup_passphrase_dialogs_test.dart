import 'package:expense_app/data/backup/backup_crypto.dart';
import 'package:expense_app/l10n/app_localizations.dart';
import 'package:expense_app/presentation/widgets/backup_passphrase_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  Future<void> Function(BuildContext) onTap,
) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => onTap(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  group('export dialog', () {
    late BackupExportChoice? result;
    var closed = false;

    Future<void> open(WidgetTester tester) async {
      result = null;
      closed = false;
      await _pump(tester, (context) async {
        result = await showExportPassphraseDialog(context);
        closed = true;
      });
    }

    Future<void> fill(WidgetTester tester, String pass, String confirm) async {
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), pass);
      await tester.enterText(fields.at(1), confirm);
    }

    testWidgets('rejects a short passphrase and stays open', (tester) async {
      await open(tester);
      await fill(tester, 'short', 'short');
      await tester.tap(find.text('Encrypt and save'));
      await tester.pump();

      expect(
        find.text('Use at least $kMinBackupPassphraseLength characters.'),
        findsOneWidget,
      );
      expect(closed, isFalse);
    });

    testWidgets('rejects a mismatched confirmation', (tester) async {
      await open(tester);
      await fill(tester, 'long enough one', 'long enough two');
      await tester.tap(find.text('Encrypt and save'));
      await tester.pump();

      expect(find.text("Passphrases don't match."), findsOneWidget);
      expect(closed, isFalse);
    });

    testWidgets('a valid passphrase is returned', (tester) async {
      await open(tester);
      await fill(tester, 'correct horse', 'correct horse');
      await tester.tap(find.text('Encrypt and save'));
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(result, isA<ExportEncrypted>());
      expect((result! as ExportEncrypted).passphrase, 'correct horse');
    });

    testWidgets('can save without encryption', (tester) async {
      await open(tester);
      await tester.tap(find.text('Save without encryption'));
      await tester.pumpAndSettle();

      expect(result, isA<ExportPlain>());
    });

    testWidgets('cancel returns null so nothing is saved', (tester) async {
      await open(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(result, isNull);
    });
  });

  group('enter-passphrase dialog', () {
    testWidgets('returns what was typed', (tester) async {
      String? result;
      await _pump(tester, (context) async {
        result = await showEnterPassphraseDialog(context);
      });
      expect(
        find.text('Wrong passphrase, or the file was changed.'),
        findsNothing,
      );

      await tester.enterText(find.byType(TextField), 'correct horse');
      await tester.tap(find.text('Unlock and restore'));
      await tester.pumpAndSettle();

      expect(result, 'correct horse');
    });

    testWidgets('shows the error after a wrong attempt and can cancel', (
      tester,
    ) async {
      var closed = false;
      String? result = 'unset';
      await _pump(tester, (context) async {
        result = await showEnterPassphraseDialog(context, wrong: true);
        closed = true;
      });

      expect(
        find.text('Wrong passphrase, or the file was changed.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(result, isNull);
    });

    testWidgets('an empty passphrase is not submitted', (tester) async {
      var closed = false;
      await _pump(tester, (context) async {
        await showEnterPassphraseDialog(context);
        closed = true;
      });
      await tester.tap(find.text('Unlock and restore'));
      await tester.pump();

      expect(closed, isFalse);
    });
  });
}
