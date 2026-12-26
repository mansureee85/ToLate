import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import '../core/services/admin_app_config_service.dart';
import '../core/services/ai_config_service.dart';
import '../core/services/push_notification_service.dart';
import '../core/services/settings_preferences_service.dart';
import '../core/speech/speech_input_service.dart';
import '../data/repositories/admin_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/community_hub_repository.dart';
import '../data/repositories/community_members_repository.dart';
import '../data/repositories/family_finance_repository.dart';
import '../data/repositories/interaction_repository.dart';
import '../data/repositories/location_reminder_repository.dart';
import '../data/repositories/location_repository.dart';
import '../data/repositories/mess_meal_repository.dart';
import '../data/repositories/property_repository.dart';
import '../data/repositories/referral_repository.dart';
import '../data/repositories/rent_ledger_repository.dart';
import '../data/repositories/review_repository.dart';
import '../data/repositories/shifting_service_repository.dart';
import '../data/repositories/social_post_repository.dart';
import '../data/repositories/tenancy_repository.dart';
import '../data/repositories/tenant_residence_repository.dart';
import 'app_router.dart';
import 'app_theme.dart';

/// Root application widget configuring dependency injection and routing.
class ToLateApp extends StatelessWidget {
  const ToLateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthRepository()),
        ChangeNotifierProvider(create: (_) => LocationRepository()),
        ChangeNotifierProvider(create: (_) => LocationReminderRepository()),
        ChangeNotifierProvider(create: (_) => PropertyRepository()),
        ChangeNotifierProvider(create: (_) => ReviewRepository()),
        ChangeNotifierProvider(create: (_) => TenancyRepository()),
        ChangeNotifierProvider(create: (_) => TenantResidenceRepository()),
        ChangeNotifierProvider(create: (_) => RentLedgerRepository()),
        ChangeNotifierProvider(create: (_) => ReferralRepository()),
        ChangeNotifierProvider(create: (_) => ShiftingServiceRepository()),
        ChangeNotifierProvider(create: (_) => SocialPostRepository()),
        ChangeNotifierProvider(create: (_) => CommunityHubRepository()),
        ChangeNotifierProvider(create: (_) => CommunityMembersRepository()),
        ChangeNotifierProvider(create: (_) => MessMealRepository()),
        ChangeNotifierProvider(create: (_) => FamilyFinanceRepository()),
        ChangeNotifierProvider(create: (_) => InteractionRepository()),
        ChangeNotifierProxyProvider<PropertyRepository, AdminRepository>(
          create: (ctx) => AdminRepository(ctx.read<PropertyRepository>()),
          update: (ctx, propertyRepo, previous) =>
              previous ?? AdminRepository(propertyRepo),
        ),
        ChangeNotifierProvider(create: (_) => AdminAppConfigService()..initialize()),
        ChangeNotifierProvider(create: (_) => AiConfigService()..initialize()),
        ChangeNotifierProvider(create: (_) => SettingsPreferencesService()..initialize()),
        ChangeNotifierProvider(create: (_) => PushNotificationService()),
        ChangeNotifierProxyProvider<AiConfigService, SpeechInputService>(
          create: (ctx) => SpeechInputService(aiConfig: ctx.read<AiConfigService>()),
          update: (ctx, aiConfig, previous) =>
              (previous ?? SpeechInputService(aiConfig: aiConfig))..updateAiConfig(aiConfig),
        ),
      ],
      child: Consumer2<SettingsPreferencesService, AdminAppConfigService>(
        builder: (context, settingsPrefs, adminCfg, _) {
          final seed = adminCfg.primaryColor;
          final liveLightTheme = AppTheme.lightTheme.copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: seed,
              primary: seed,
            ),
            appBarTheme: AppTheme.lightTheme.appBarTheme.copyWith(
              foregroundColor: seed,
            ),
          );
          final liveDarkTheme = ThemeData.dark(useMaterial3: true).copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: seed,
              brightness: Brightness.dark,
            ),
          );
          return MaterialApp.router(
            title: '${adminCfg.appName} - Bangladesh Property Marketplace',
            debugShowCheckedModeBanner: false,
            theme: liveLightTheme,
            darkTheme: liveDarkTheme,
            themeMode: (settingsPrefs.isDarkMode || adminCfg.enableDarkMode)
                ? ThemeMode.dark
                : ThemeMode.light,
            routerConfig: AppRouter.router,
            locale: settingsPrefs.locale,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('bn', 'BD'), // Bangla (Bangladesh)
              Locale('en', 'US'), // English
            ],
          );
        },
      ),
    );
  }
}

