import 'package:expense_app/presentation/screens/legal_document_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('privacy policy asset loads and renders', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: LegalDocumentScreen(
        title: 'Privacy',
        assetPath: 'assets/legal/privacy_en.md',
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('Privacy Policy'), findsWidgets);
    // Section 2.3 is below the fold of the lazily built list.
    final crashReports = find.textContaining(
      '2.3 Crash reports',
      findRichText: true,
    );
    await tester.scrollUntilVisible(
      crashReports,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(crashReports, findsOneWidget);
    expect(find.textContaining('{{', findRichText: true), findsNothing);
    expect(find.textContaining('(Optional)', findRichText: true), findsNothing);
  });
}
