import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/repositories/finance_repository.dart';
import '../shared/controllers/finance_provider.dart';
import '../shared/widgets/global_voice_mic_overlay.dart';
import '../core/config/app_config_notifier.dart';
import '../features/admin/domain/entities/app_config.dart';
import '../features/admin/presentation/utils/color_hex_converter.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

class ParibarikKhorochApp extends StatefulWidget {
  final FinanceRepository repository;
  final String initialRoute;

  /// Exposed so the host shell's hardware Back handler can pop nested
  /// Paribarik Khoroch screens step-by-step before leaving the tab.
  static GlobalKey<NavigatorState>? activeNavigatorKey;

  const ParibarikKhorochApp({
    super.key,
    required this.repository,
    this.initialRoute = AppRoutes.splash,
  });

  @override
  State<ParibarikKhorochApp> createState() => _ParibarikKhorochAppState();
}

class _ParibarikKhorochAppState extends State<ParibarikKhorochApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalVoiceRouteObserver _routeObserver = GlobalVoiceRouteObserver();

  @override
  void initState() {
    super.initState();
    ParibarikKhorochApp.activeNavigatorKey = _navigatorKey;
  }

  @override
  void dispose() {
    if (ParibarikKhorochApp.activeNavigatorKey == _navigatorKey) {
      ParibarikKhorochApp.activeNavigatorKey = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<FinanceProvider>(
      create: (_) => FinanceProvider(widget.repository)..init(),
      child: ValueListenableBuilder<AppConfig>(
        valueListenable: AppConfigNotifier.instance,
        builder: (context, config, _) {
          final primary = ColorHexConverter.fromHex(config.theme.primaryColor);
          final accent = ColorHexConverter.fromHex(config.theme.accentColor);

          final customTheme = AppTheme.lightTheme.copyWith(
            colorScheme: AppTheme.lightTheme.colorScheme.copyWith(
              primary: primary,
              secondary: accent,
            ),
            appBarTheme: AppTheme.lightTheme.appBarTheme.copyWith(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              titleSpacing: 4,
              titleTextStyle: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            tabBarTheme: const TabBarThemeData(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: Colors.white,
            ),
          );

          return MaterialApp(
            navigatorKey: _navigatorKey,
            navigatorObservers: [_routeObserver],
            title: config.branding.appName,
            debugShowCheckedModeBanner: false,
            theme: customTheme,
            darkTheme: config.theme.enableDarkMode ? ThemeData.dark(useMaterial3: true) : null,
            initialRoute: widget.initialRoute,
            routes: AppRoutes.routes,
            builder: (context, child) => GlobalVoiceMicOverlay(
              navigatorKey: _navigatorKey,
              routeObserver: _routeObserver,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }
}

