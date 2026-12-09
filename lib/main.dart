import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'core/ads/ads_controller.dart';
import 'core/config/firebase_auth_platform.dart';
import 'core/di/app_dependencies.dart';
import 'core/diagnostics/crash_reporter.dart';
import 'core/notifications/local_notification_service.dart';
import 'core/preferences/app_preferences.dart';
import 'core/purchase/purchase_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'presentation/providers/account_provider.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/backup_provider.dart';
import 'presentation/providers/budget_provider.dart';
import 'presentation/providers/category_provider.dart';
import 'presentation/providers/expense_provider.dart';
import 'presentation/providers/income_provider.dart';
import 'presentation/providers/lock_provider.dart';
import 'presentation/providers/purchase_provider.dart';
import 'presentation/providers/recurring_provider.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/providers/udhar_provider.dart';
import 'presentation/screens/app_lock_screen.dart';
import 'presentation/widgets/ads/ads_lifecycle_wrapper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  await _lockPortraitOnPhones();
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  final sharedPrefs = await SharedPreferences.getInstance();
  await AppPreferences.migrateInstallPrefs(sharedPrefs);
  await AppPreferences.migrateLegalTermsGrandfather(sharedPrefs);
  final appPreferences = AppPreferences(sharedPrefs);

  if (firebaseAuthSupportedPlatform) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } on FirebaseException catch (e) {
      // Native Android often registers [DEFAULT] via google-services before Dart runs;
      // Dart's Firebase.apps can still look empty, so initializeApp throws duplicate-app.
      final code = e.code.toLowerCase();
      if (!code.contains('duplicate')) rethrow;
    }
    await CrashReporter.install();
  }

  final dependencies = AppDependencies();

  final authProvider = AuthProvider(
    prefs: appPreferences,
    firebaseAuthEnabled: firebaseAuthSupportedPlatform,
    databaseHelper: dependencies.databaseHelper,
    backupService: dependencies.backups,
  );

  final adsController = (Platform.isAndroid || Platform.isIOS)
      ? AdsController.mobile()
      : AdsController.disabled();

  // Paying users never start the ads SDK (no consent form, no ad requests).
  if (appPreferences.adsRemoved) {
    adsController.disableAllAds();
  }

  final purchaseService = PurchaseService(appPreferences: appPreferences);

  runApp(
    MyApp(
      dependencies: dependencies,
      appPreferences: appPreferences,
      authProvider: authProvider,
      adsController: adsController,
      purchaseService: purchaseService,
    ),
  );

  // Network- and plugin-bound setup runs after the first frame so a slow
  // connection can never hold the app on the splash screen.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(
      _initAfterFirstFrame(
        appPreferences: appPreferences,
        adsController: adsController,
        purchaseService: purchaseService,
      ),
    );
  });
}

Future<void> _initAfterFirstFrame({
  required AppPreferences appPreferences,
  required AdsController adsController,
  required PurchaseService purchaseService,
}) async {
  if (Platform.isAndroid || Platform.isIOS) {
    try {
      await LocalNotificationService.instance.initialize();
      await LocalNotificationService.instance.rescheduleAllFromPrefs(
        appPreferences,
      );
    } catch (e, st) {
      CrashReporter.recordNonFatal(e, st, reason: 'notifications init');
    }
  }

  try {
    await purchaseService.init();
  } catch (e, st) {
    CrashReporter.recordNonFatal(e, st, reason: 'purchase init');
  }

  // Re-check after purchase init: a restored purchase may have just landed.
  final runAdsBootstrap =
      adsController.isSupported &&
      firebaseAuthSupportedPlatform &&
      !appPreferences.adsRemoved;
  debugPrint('[ExpenseAds] startup: runAdsBootstrap=$runAdsBootstrap');
  if (runAdsBootstrap) {
    await adsController.bootstrap();
  }
}

/// Phones stay portrait; tablets and unfolded foldables may rotate.
///
/// Uses the Material compact-width breakpoint (600 dp shortest side). If the
/// size is not known yet it falls back to the phone behaviour.
Future<void> _lockPortraitOnPhones() async {
  final views = WidgetsBinding.instance.platformDispatcher.views;
  final view = views.isEmpty ? null : views.first;
  final shortestSide = view == null || view.devicePixelRatio == 0
      ? 0.0
      : view.physicalSize.shortestSide / view.devicePixelRatio;
  if (shortestSide >= 600) return;
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
}

ThemeData _themeForLockOverlay(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.dark:
      return buildDarkTheme();
    case ThemeMode.light:
      return buildLightTheme();
    case ThemeMode.system:
      final brightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      return brightness == Brightness.dark
          ? buildDarkTheme()
          : buildLightTheme();
  }
}

Locale _localeForLockOverlay() {
  const supported = AppLocalizations.supportedLocales;
  final platform = WidgetsBinding.instance.platformDispatcher.locale;
  for (final locale in supported) {
    if (locale.languageCode == platform.languageCode) {
      return locale;
    }
  }
  return supported.first;
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    required this.dependencies,
    required this.appPreferences,
    required this.authProvider,
    required this.adsController,
    required this.purchaseService,
  });

  final AppDependencies dependencies;
  final AppPreferences appPreferences;
  final AuthProvider authProvider;
  final AdsController adsController;
  final PurchaseService purchaseService;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late final GoRouter _router = AppRouter.create(
    widget.appPreferences,
    widget.authProvider,
  );

  bool _wasPermissionGranted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkInitialPermission();
  }

  Future<void> _checkInitialPermission() async {
    if (Platform.isAndroid || Platform.isIOS) {
      _wasPermissionGranted = await Permission.notification.isGranted;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onAppResumed();
    }
  }

  Future<void> _onAppResumed() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;

    final isGranted = await Permission.notification.isGranted;
    // If it changed from not granted -> granted (e.g. user toggled in settings)
    if (isGranted && !_wasPermissionGranted) {
      debugPrint(
        '[MyApp] Notification permission newly granted on resume. Rescheduling...',
      );
      await LocalNotificationService.instance.rescheduleAllFromPrefs(
        widget.appPreferences,
      );
    }
    _wasPermissionGranted = isGranted;
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppDependencies>.value(value: widget.dependencies),
        Provider<AppPreferences>.value(value: widget.appPreferences),
        ChangeNotifierProvider.value(value: widget.adsController),
        ChangeNotifierProvider.value(value: widget.authProvider),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(widget.appPreferences),
        ),
        ChangeNotifierProvider(
          create: (_) => LockProvider(widget.appPreferences),
        ),
        ChangeNotifierProvider(
          create: (_) => BackupProvider(service: widget.dependencies.backups),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              BudgetProvider(repository: widget.dependencies.budgets),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              AccountProvider(repository: widget.dependencies.accounts),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              CategoryProvider(repository: widget.dependencies.categories),
        ),
        ChangeNotifierProvider(
          create: (_) => RecurringProvider(
            recurringRepository: widget.dependencies.recurring,
            expenseRepository: widget.dependencies.expenses,
            incomeRepository: widget.dependencies.incomes,
            categoryRepository: widget.dependencies.categories,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => PurchaseProvider(
            service: widget.purchaseService,
            prefs: widget.appPreferences,
            adsController: widget.adsController,
          ),
        ),
        // The account provider lives for the whole app and is never replaced,
        // so these read it once instead of re-resolving it on every update.
        ChangeNotifierProvider(
          create: (context) => ExpenseProvider(
            repository: widget.dependencies.expenses,
            budgetRepository: widget.dependencies.budgets,
            accountProvider: context.read<AccountProvider>(),
            appPreferences: widget.appPreferences,
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => UdharProvider(
            repository: widget.dependencies.udhar,
            accountProvider: context.read<AccountProvider>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => IncomeProvider(
            repository: widget.dependencies.incomes,
            accountProvider: context.read<AccountProvider>(),
          ),
        ),
      ],
      child: Consumer2<LockProvider, SettingsProvider>(
        builder: (context, lock, settings, _) {
          return Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              // While locked, the app underneath must not be reachable by
              // screen readers or keyboard/switch focus.
              ExcludeSemantics(
                excluding: lock.needsLockOverlay,
                child: ExcludeFocus(
                  excluding: lock.needsLockOverlay,
                  child: AdsLifecycleWrapper(
                    router: _router,
                    child: MaterialApp.router(
                      title: 'Expense Manager',
                      debugShowCheckedModeBanner: false,
                      themeMode: settings.themeMode,
                      locale: settings.locale,
                      theme: buildLightTheme(),
                      darkTheme: buildDarkTheme(),
                      localizationsDelegates:
                          AppLocalizations.localizationsDelegates,
                      supportedLocales: AppLocalizations.supportedLocales,
                      localeResolutionCallback: (locale, supportedLocales) {
                        if (locale == null) return supportedLocales.first;
                        for (final supported in supportedLocales) {
                          if (supported.languageCode == locale.languageCode) {
                            return supported;
                          }
                        }
                        return supportedLocales.first;
                      },
                      routerConfig: _router,
                    ),
                  ),
                ),
              ),
              if (lock.needsLockOverlay)
                Positioned.fill(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Localizations(
                      locale: _localeForLockOverlay(),
                      delegates: AppLocalizations.localizationsDelegates,
                      child: Theme(
                        data: _themeForLockOverlay(settings.themeMode),
                        child: const AppLockScreen(),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
