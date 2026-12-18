import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tolate/app/app.dart';
import 'package:tolate/core/constants/app_constants.dart';
import 'package:tolate/core/services/ai_config_service.dart';
import 'package:tolate/core/widgets/app_logo.dart';
import 'package:tolate/data/repositories/admin_repository.dart';
import 'package:tolate/data/repositories/auth_repository.dart';
import 'package:tolate/data/repositories/property_repository.dart';
import 'package:tolate/features/admin/presentation/admin_ai_settings_screen.dart';
import 'package:tolate/features/auth/presentation/login_phone_screen.dart';
import 'package:tolate/features/auth/presentation/splash_screen.dart';
import 'package:tolate/features/auth/presentation/widgets/auth_divider.dart';
import 'package:tolate/features/auth/presentation/widgets/google_sign_in_button.dart';
import 'package:tolate/features/auth/presentation/widgets/phone_input_field.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('ToLateApp smoke and animated splash launch test', (WidgetTester tester) async {
    await tester.pumpWidget(const ToLateApp());
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(ToLateApp), findsOneWidget);
    expect(find.byType(AppLogo), findsOneWidget);
    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text(AppConstants.appBadgeBn), findsOneWidget);
    expect(find.text(AppConstants.appOpeningSloganBn), findsOneWidget);
  });

  testWidgets('Animated SplashScreen displays brand logo, slogan, and trust pillars', (WidgetTester tester) async {
    final authRepo = AuthRepository();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthRepository>.value(
        value: authRepo,
        child: const MaterialApp(
          home: SplashScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.byType(AppLogo), findsOneWidget);
    expect(find.text('টু-লেট বাংলাদেশ'), findsOneWidget);
    expect(find.text('আপনার স্বপ্নের ঠিকানা, বিশ্বস্ত ও ঝামেলামুক্ত'), findsOneWidget);
    expect(find.text(AppConstants.appTrustPillarsBn), findsOneWidget);
  });

  testWidgets('AdminAiSettingsScreen allows Super Admin to save Gemini API Key and logs audit record', (WidgetTester tester) async {
    final authRepo = AuthRepository();
    await authRepo.adminLogin(
      adminEmail: 'admin@tolate.bd',
      adminPassword: 'ToLateSecure2026!',
      securityKey: 'BD_ADMIN_AUTHORIZED',
    );
    final propRepo = PropertyRepository();
    final adminRepo = AdminRepository(propRepo);
    final aiConfig = AiConfigService();
    await aiConfig.initialize();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthRepository>.value(value: authRepo),
          ChangeNotifierProvider<AdminRepository>.value(value: adminRepo),
          ChangeNotifierProvider<AiConfigService>.value(value: aiConfig),
        ],
        child: const MaterialApp(
          home: AdminAiSettingsScreen(),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'AIzaSyNewDynamicAdminKey2026');
    await tester.pump();

    final saveBtnFinder = find.text('সংরক্ষণ করুন (Save Key)');
    await tester.ensureVisible(saveBtnFinder);
    await tester.pumpAndSettle();
    await tester.tap(saveBtnFinder);
    await tester.pumpAndSettle();

    expect(aiConfig.apiKey, 'AIzaSyNewDynamicAdminKey2026');
    expect(adminRepo.auditLogs.any((l) => l.action == 'UPDATE_GEMINI_AI_CONFIG'), isTrue);
    expect(find.text('Gemini API কনফিগারেশন সফলভাবে সংরক্ষিত হয়েছে!'), findsOneWidget);
  });

  testWidgets('GoogleSignInButton renders with correct label and handles tap', (WidgetTester tester) async {
    bool tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoogleSignInButton(
            onPressed: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Google দিয়ে সাইন ইন / সাইন আপ করুন'), findsOneWidget);
    await tester.tap(find.byType(GoogleSignInButton));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets('AuthDivider renders correctly with custom text', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AuthDivider(label: 'অথবা মোবাইল নম্বর দিয়ে'),
        ),
      ),
    );

    expect(find.text('অথবা মোবাইল নম্বর দিয়ে'), findsOneWidget);
    expect(find.byType(Divider), findsNWidgets(2));
  });

  testWidgets('LoginPhoneScreen displays AppLogo, Google sign-in and usual phone option', (WidgetTester tester) async {
    final authRepo = AuthRepository();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthRepository>.value(
        value: authRepo,
        child: const MaterialApp(
          home: LoginPhoneScreen(),
        ),
      ),
    );

    expect(find.byType(AppLogo), findsOneWidget);
    expect(find.byType(GoogleSignInButton), findsOneWidget);
    expect(find.byType(AuthDivider), findsOneWidget);
    expect(find.byType(PhoneInputField), findsOneWidget);
    expect(find.text('ওটিপি পাঠান'), findsOneWidget);
  });
}
