import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/admin/presentation/admin_ai_settings_screen.dart';
import '../features/admin/presentation/admin_app_control_screen.dart';
import '../features/admin/presentation/admin_audit_log_screen.dart';
import '../features/admin/presentation/admin_dashboard_screen.dart';
import '../features/admin/presentation/admin_hospital_queue_screen.dart';
import '../features/admin/presentation/admin_listing_queue_screen.dart';
import '../features/admin/presentation/admin_location_manager_screen.dart';
import '../features/admin/presentation/admin_login_screen.dart';
import '../features/admin/presentation/admin_reports_queue_screen.dart';
import '../features/admin/presentation/admin_shell_screen.dart';
import '../features/admin/presentation/admin_users_screen.dart';
import '../features/admin/presentation/admin_verification_center_screen.dart';
import '../features/auth/presentation/email_verification_screen.dart';
import '../features/auth/presentation/login_phone_screen.dart';
import '../features/auth/presentation/onboarding_screen.dart';
import '../features/auth/presentation/otp_verification_screen.dart';
import '../features/auth/presentation/role_selection_screen.dart';
import '../features/auth/presentation/splash_screen.dart';
import '../features/feed/presentation/home_feed_screen.dart';
import '../features/interactions/presentation/chat_screen.dart';
import '../features/interactions/presentation/inbox_screen.dart';
import '../features/interactions/presentation/inquiries_dashboard_screen.dart';
import '../features/interactions/presentation/notifications_screen.dart';
import '../features/interactions/presentation/rent_agreement_screen.dart';
import '../features/interactions/presentation/rent_ledger_screen.dart';
import '../features/interactions/presentation/viewing_requests_screen.dart';
import '../features/profile/presentation/current_residence_screen.dart';
import '../features/profile/presentation/edit_profile_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/profile/presentation/public_user_profile_screen.dart';
import '../features/profile/presentation/referral_screen.dart';
import '../features/profile/presentation/settings_privacy_screen.dart';
import '../features/profile/presentation/verify_phone_screen.dart';
import '../paribarik_khoroch/paribarik_khoroch_embedded_host.dart';
import '../features/services/presentation/hospital_wayfinder_screen.dart';
import '../features/services/presentation/kindergarten_hub_screen.dart';
import '../features/services/presentation/student_mess_finance_hub_screen.dart';
import '../features/services/presentation/shifting_services_screen.dart';
import '../features/services/presentation/tutor_coaching_hub_screen.dart';
import '../paribarik_khoroch/features/smart_location/presentation/screens/smart_location_screen.dart';
import '../features/services/presentation/wifi_isp_hub_screen.dart';
import '../features/properties/presentation/building_setup_screen.dart';
import '../features/properties/presentation/compare_properties_screen.dart';
import '../features/properties/presentation/my_buildings_screen.dart';
import '../features/properties/presentation/property_details_screen.dart';
import '../features/properties/presentation/property_wizard_start_screen.dart';
import '../features/search/presentation/saved_searches_screen.dart';
import '../features/search/presentation/search_results_screen.dart';
import '../features/search/presentation/search_wizard_screen.dart';
import 'customer_shell.dart';
import 'route_names.dart';

/// App Router configuration with ShellRoute and URL matching.
class AppRouter {
  static final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');
  static final GlobalKey<NavigatorState> _shellNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'customerShell');
  static final GlobalKey<NavigatorState> _adminShellNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'adminShell');

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RouteNames.splash,
    routes: [
      // 1. Launch & Auth Routes
      GoRoute(
        path: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteNames.onboarding,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const OnboardingScreen(),
          transitionDuration: const Duration(milliseconds: 420),
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      ),
      GoRoute(
        path: RouteNames.loginPhone,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const LoginPhoneScreen(),
          transitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      ),
      GoRoute(
        path: RouteNames.otpVerify,
        builder: (context, state) => const OtpVerificationScreen(),
      ),
      GoRoute(
        path: RouteNames.verifyEmail,
        builder: (context, state) => const EmailVerificationScreen(),
      ),
      GoRoute(
        path: RouteNames.roleSelection,
        builder: (context, state) => const RoleSelectionScreen(),
      ),

      // 2. Main Customer Shell Navigation
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => CustomerShell(child: child),
        routes: [
          GoRoute(
            path: RouteNames.home,
            builder: (context, state) => const HomeFeedScreen(),
          ),
          GoRoute(
            path: RouteNames.postProperty,
            builder: (context, state) => const PropertyWizardStartScreen(),
          ),
          GoRoute(
            path: RouteNames.familyFinance,
            builder: (context, state) => const ParibarikKhorochEmbeddedHost(),
          ),
          GoRoute(
            path: RouteNames.messMealManager,
            builder: (context, state) => const StudentMessFinanceHubScreen(),
          ),
          GoRoute(
            path: RouteNames.profile,
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),

      // 3. Sub-pages
      GoRoute(
        path: RouteNames.saved,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SavedSearchesScreen(),
      ),
      GoRoute(
        path: RouteNames.searchWizard,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SearchWizardScreen(),
      ),
      GoRoute(
        path: RouteNames.searchResults,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => SearchResultsScreen(
          queryParameters: state.uri.queryParameters,
        ),
      ),
      GoRoute(
        path: '/property/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => PropertyDetailsScreen(
          listingId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RouteNames.myBuildings,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const MyBuildingsScreen(),
      ),
      GoRoute(
        path: RouteNames.compareProperties,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ComparePropertiesScreen(),
      ),
      GoRoute(
        path: RouteNames.rentAgreement,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RentAgreementScreen(),
      ),
      GoRoute(
        path: RouteNames.editProfile,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.currentResidence,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CurrentResidenceScreen(),
      ),
      GoRoute(
        path: RouteNames.buildingSetup,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BuildingSetupScreen(),
      ),
      GoRoute(
        path: RouteNames.publicProfile,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => PublicUserProfileScreen(
          userId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RouteNames.verifyPhone,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const VerifyPhoneScreen(),
      ),
      GoRoute(
        path: RouteNames.referral,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ReferralScreen(),
      ),
      GoRoute(
        path: RouteNames.shiftingServices,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ShiftingServicesScreen(),
      ),
      GoRoute(
        path: RouteNames.kindergartenHub,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const KindergartenHubScreen(),
      ),
      GoRoute(
        path: RouteNames.wifiIspHub,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const WifiIspHubScreen(),
      ),
      GoRoute(
        path: RouteNames.locationReminders,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SmartLocationScreen(),
      ),
      GoRoute(
        path: RouteNames.tutorCoachingHub,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const TutorCoachingHubScreen(),
      ),
      GoRoute(
        path: RouteNames.hospitalWayfinder,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const HospitalWayfinderScreen(),
      ),
      GoRoute(
        path: RouteNames.settings,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SettingsPrivacyScreen(),
      ),
      GoRoute(
        path: RouteNames.inquiries,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const InquiriesDashboardScreen(),
      ),
      GoRoute(
        path: RouteNames.viewings,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ViewingRequestsScreen(),
      ),
      GoRoute(
        path: RouteNames.notifications,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: RouteNames.inbox,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const InboxScreen(),
      ),
      GoRoute(
        path: RouteNames.chat,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ChatScreen(
          conversationId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RouteNames.rentLedger,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RentLedgerScreen(),
      ),

      // 4. Admin Web Panel
      GoRoute(
        path: RouteNames.adminLogin,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AdminLoginScreen(),
      ),
      ShellRoute(
        navigatorKey: _adminShellNavigatorKey,
        builder: (context, state, child) => AdminShellScreen(child: child),
        routes: [
          GoRoute(
            path: RouteNames.adminDashboard,
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: RouteNames.adminListings,
            builder: (context, state) => const AdminListingQueueScreen(),
          ),
          GoRoute(
            path: RouteNames.adminUsers,
            builder: (context, state) => const AdminUsersScreen(),
          ),
          GoRoute(
            path: RouteNames.adminVerification,
            builder: (context, state) => const AdminVerificationCenterScreen(),
          ),
          GoRoute(
            path: RouteNames.adminReports,
            builder: (context, state) => const AdminReportsQueueScreen(),
          ),
          GoRoute(
            path: RouteNames.adminLocations,
            builder: (context, state) => const AdminLocationManagerScreen(),
          ),
          GoRoute(
            path: RouteNames.adminHospitals,
            builder: (context, state) => const AdminHospitalQueueScreen(),
          ),
          GoRoute(
            path: RouteNames.adminAiSettings,
            builder: (context, state) => const AdminAiSettingsScreen(),
          ),
          GoRoute(
            path: RouteNames.adminAppControl,
            builder: (context, state) => const AdminAppControlScreen(),
          ),
          GoRoute(
            path: RouteNames.adminAudit,
            builder: (context, state) => const AdminAuditLogScreen(),
          ),
        ],
      ),
    ],
  );
}

