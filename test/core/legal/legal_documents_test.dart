import 'dart:io';

import 'package:expense_app/core/legal/legal_documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('every placeholder in the bundled legal files is filled', () {
    for (final path in [
      'assets/legal/privacy_en.md',
      'assets/legal/terms_en.md',
    ]) {
      final filled = fillLegalUrls(File(path).readAsStringSync());
      expect(filled, isNot(contains('{{')), reason: path);
    }
    expect(
      fillLegalUrls('{{DELETE_URL}}'),
      'https://ng-expensetracker.blogspot.com/p/delete-account.html',
    );
  });

  group('openLegalDocument', () {
    late List<String> pushed;
    late List<Uri> launched;

    Future<void> tapOpen(
      WidgetTester tester, {
      required bool reachable,
      bool launchOk = true,
    }) async {
      pushed = [];
      launched = [];
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => TextButton(
              onPressed: () => openLegalDocument(
                context,
                LegalDocument.deleteAccount,
                isReachable: (_) async => reachable,
                launch: (uri) async {
                  launched.add(uri);
                  return launchOk;
                },
              ),
              child: const Text('open'),
            ),
          ),
          GoRoute(
            path: '/privacy',
            builder: (_, state) {
              pushed.add(state.uri.path);
              return const Text('offline copy');
            },
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('opens the web page when online', (tester) async {
      await tapOpen(tester, reachable: true);
      expect(launched.single.toString(), LegalDocument.deleteAccount.url);
      expect(pushed, isEmpty);
    });

    testWidgets('shows the bundled copy when offline', (tester) async {
      await tapOpen(tester, reachable: false);
      expect(launched, isEmpty);
      expect(pushed, ['/privacy']);
    });

    testWidgets('shows the bundled copy when no browser opens it',
        (tester) async {
      await tapOpen(tester, reachable: true, launchOk: false);
      expect(pushed, ['/privacy']);
    });
  });
}
