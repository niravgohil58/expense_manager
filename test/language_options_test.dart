import 'package:expense_app/l10n/app_localizations.dart';
import 'package:expense_app/presentation/screens/select_language_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('language picker offers exactly the supported locales', () {
    final offered = appLanguageOptions.map((l) => l['code']).toSet();
    final supported = AppLocalizations.supportedLocales
        .map((l) => l.languageCode)
        .toSet();
    expect(offered, supported);
    expect(appLanguageOptions.length, supported.length, reason: 'duplicates');
  });
}
