import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'app/data/local/isar/services/auth/pengguna/auth_service.dart';
import 'app/data/local/isar/services/main/isar_service.dart';
import 'app/routes/app_pages.dart';

import 'core/constants/app_color.dart';
import 'core/constants/app_typography.dart';
import 'core/theme/app_dark_theme.dart';
import 'core/theme/app_light_theme.dart';
import 'core/theme/app_theme_service.dart';
import 'core/theme/theme_controller.dart';
import 'core/widget/action/app_button.dart';

import 'core/widget/ads/app_open_ad_manager.dart';
import 'core/widget/ads/lifecycle/app_lifecycle_reactor.dart';
import 'core/widget/ads/lifecycle/app_startup_gate.dart';
import 'localization/app_translations.dart';
import 'localization/localization_service.dart';

Future<void> main() async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);

      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);

        if (kDebugMode) {
          debugPrint('FlutterError: ${details.exception}');

          debugPrintStack(stackTrace: details.stack);
        }
      };

      runApp(const Doclock());
    },
    (error, stackTrace) {
      debugPrint('Uncaught application error: $error');

      debugPrintStack(stackTrace: stackTrace);
    },
  );
}

class Doclock extends StatefulWidget {
  const Doclock({super.key});

  @override
  State<Doclock> createState() => _DoclockState();
}

class _DoclockState extends State<Doclock> {
  late final Future<void> _startupFuture;

  @override
  void initState() {
    super.initState();

    _startupFuture = _initializeApplication();
  }

  Future<void> _initializeApplication() async {
    await MobileAds.instance.initialize();

    unawaited(AppOpenAdManager.instance.loadAd());

    await IsarService.instance.init();

    await Get.putAsync<AuthServicePengguna>(
      () => AuthServicePengguna().init(),
      permanent: true,
    );

    await Get.putAsync<AppThemeService>(
      () => AppThemeService().init(),
      permanent: true,
    );

    await Get.putAsync<LocalizationService>(
      () => LocalizationService().init(),
      permanent: true,
    );

    Get.put(ThemeController(), permanent: true);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _startupFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _StartupScreen();
        }

        if (snapshot.hasError) {
          return _StartupErrorScreen(
            error: snapshot.error,
            stackTrace: snapshot.stackTrace,
          );
        }

        return const AppStartupGate(child: _Application());
      },
    );
  }
}

class _Application extends StatefulWidget {
  const _Application();

  @override
  State<_Application> createState() => _ApplicationState();
}

class _ApplicationState extends State<_Application> {
  late final AppLifecycleReactor _appLifecycleReactor;

  @override
  void initState() {
    super.initState();

    _appLifecycleReactor = AppLifecycleReactor(
      adManager: AppOpenAdManager.instance,
    );

    _appLifecycleReactor.start();
  }

  @override
  void dispose() {
    _appLifecycleReactor.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeService = Get.find<AppThemeService>();
    final localization = Get.find<LocalizationService>();

    return Obx(() {
      return GetMaterialApp(
        title: 'Application',
        initialRoute: AppPages.initial,
        getPages: AppPages.routes,
        theme: AppLightTheme.theme,
        darkTheme: AppDarkTheme.theme,
        themeMode: themeService.themeMode,
        translations: AppTranslations(),
        locale: localization.currentLocale.value,
        debugShowCheckedModeBanner: false,
        defaultTransition: Transition.noTransition,
        transitionDuration: Duration.zero,
        builder: (context, child) {
          ErrorWidget.builder = (FlutterErrorDetails details) {
            return _ApplicationErrorScreen(details: details);
          };

          return child ?? const SizedBox.shrink();
        },
      );
    });
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppLightTheme.theme,
      darkTheme: AppDarkTheme.theme,
      themeMode: ThemeMode.system,
      home: const Scaffold(
        body: Center(
          child: SizedBox(
            width: 100,
            height: 100,
            child: Image(
              image: AssetImage(
                'material/assets/logo/doclock-primary-logo.png',
              ),
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.error, required this.stackTrace});

  final Object? error;
  final StackTrace? stackTrace;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppLightTheme.theme,
      home: Scaffold(
        backgroundColor: AppColor.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppColor.danger.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.error_outline_rounded,
                        color: AppColor.danger,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Gagal Memulai Aplikasi',
                      textAlign: TextAlign.center,
                      style: AppTypography.title2().copyWith(
                        color: AppColor.textPrimary,
                        fontWeight: AppTypography.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Aplikasi tidak dapat melakukan inisialisasi. '
                      'Silakan coba kembali.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall().copyWith(
                        color: AppColor.textSecondary,
                        height: 1.6,
                      ),
                    ),
                    if (kDebugMode) ...[
                      const SizedBox(height: 24),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColor.neutral100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColor.borderSubtle),
                        ),
                        child: Text(
                          '$error',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySmall().copyWith(
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ApplicationErrorScreen extends StatelessWidget {
  const _ApplicationErrorScreen({required this.details});

  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColor.background,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppColor.danger.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.error_outline_rounded,
                        color: AppColor.danger,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Oops! An Error Occurred',
                      textAlign: TextAlign.center,
                      style: AppTypography.title2().copyWith(
                        color: AppColor.textPrimary,
                        fontWeight: AppTypography.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'An error occurred while running the app. '
                      'Please try again in a few moments or contact '
                      'leafbyteid@gmail.com for further assistance.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall().copyWith(
                        color: AppColor.textSecondary,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 32),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColor.neutral100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColor.borderSubtle),
                      ),
                      child: Text(
                        kDebugMode
                            ? details.exceptionAsString()
                            : 'Aplikasi mengalami kendala tidak terduga. '
                                  'Silakan coba kembali beberapa saat lagi.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall().copyWith(
                          color: AppColor.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: AppButton(
                        text: 'Back To Home',
                        type: AppTipeTombol.primary,
                        height: 48,
                        onPressed: () {
                          Navigator.of(context).maybePop();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
