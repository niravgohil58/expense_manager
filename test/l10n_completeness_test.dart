import 'dart:convert';
import 'dart:io';

import 'package:expense_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _arb(String locale) =>
    jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((k) => !k.startsWith('@')).toSet();

/// `{name}` placeholders used in a message, ignoring plural syntax.
Set<String> _placeholders(String message) {
  final names = <String>{};
  // `{count, plural, ...}` declares `count`; inner `{count}` repeats it.
  for (final m in RegExp(r'\{(\w+)\s*(?:\}|,)').allMatches(message)) {
    names.add(m.group(1)!);
  }
  names.removeAll({'plural', 'other'});
  return names;
}

void main() {
  final en = _arb('en');
  final locales = AppLocalizations.supportedLocales
      .map((l) => l.languageCode)
      .where((c) => c != 'en')
      .toList();

  test('every supported locale has an ARB file', () {
    for (final code in locales) {
      expect(File('lib/l10n/app_$code.arb').existsSync(), isTrue, reason: code);
    }
  });

  for (final code in locales) {
    test('$code translates every English message', () {
      final arb = _arb(code);
      final missing = _messageKeys(en).difference(_messageKeys(arb));
      expect(missing, isEmpty, reason: '$code is missing $missing');
    });

    test('$code uses the same placeholders as English', () {
      final arb = _arb(code);
      for (final key in _messageKeys(en)) {
        final translated = arb[key];
        if (translated is! String) continue;
        expect(
          _placeholders(translated),
          _placeholders(en[key] as String),
          reason: '$code/$key: "$translated"',
        );
      }
    });
  }

  group('PIN attempts message', () {
    test('English uses singular and plural correctly', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(l10n.lockAttemptsLeft(1), 'Incorrect PIN (1 attempt left)');
      expect(l10n.lockAttemptsLeft(4), 'Incorrect PIN (4 attempts left)');
    });

    test('other languages interpolate the count', () {
      for (final code in locales) {
        final l10n = lookupAppLocalizations(Locale(code));
        expect(l10n.lockAttemptsLeft(4), contains('4'), reason: code);
        expect(l10n.lockAttemptsLeft(1), contains('1'), reason: code);
      }
    });
  });

  test('report reminder subtitle includes the day in every language', () {
    for (final code in ['en', ...locales]) {
      final l10n = lookupAppLocalizations(Locale(code));
      expect(l10n.notifReportSubtitle(7), contains('7'), reason: code);
    }
  });
}
