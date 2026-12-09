import 'package:expense_app/core/ads/ads_controller.dart';
import 'package:expense_app/core/di/app_dependencies.dart';
import 'package:expense_app/core/preferences/app_preferences.dart';
import 'package:expense_app/core/purchase/purchase_service.dart';
import 'package:expense_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/test_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('first launch shows onboarding when not completed', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'app_language_code': 'en',
    });
    final prefs = await SharedPreferences.getInstance();
    await AppPreferences.migrateInstallPrefs(prefs);

    final appPrefs = AppPreferences(prefs);
    expect(appPrefs.onboardingCompleted, isFalse);

    await tester.pumpWidget(MyApp(
      dependencies: AppDependencies(),
      appPreferences: appPrefs,
      authProvider: testAuthProvider(appPrefs),
      adsController: AdsController.disabled(),
      purchaseService: PurchaseService(appPreferences: appPrefs),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Welcome'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
