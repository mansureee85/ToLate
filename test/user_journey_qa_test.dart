import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tolate/app/app_theme.dart';
import 'package:tolate/core/constants/property_enums.dart';
import 'package:tolate/core/services/ai_config_service.dart';
import 'package:tolate/core/services/push_notification_service.dart';
import 'package:tolate/core/services/settings_preferences_service.dart';
import 'package:tolate/core/speech/speech_input_service.dart';
import 'package:tolate/data/models/property_listing_model.dart';
import 'package:tolate/data/models/user_model.dart';
import 'package:tolate/data/repositories/auth_repository.dart';
import 'package:tolate/data/repositories/community_hub_repository.dart';
import 'package:tolate/data/repositories/interaction_repository.dart';
import 'package:tolate/data/repositories/location_repository.dart';
import 'package:tolate/data/repositories/property_repository.dart';
import 'package:tolate/data/repositories/referral_repository.dart';
import 'package:tolate/data/repositories/rent_ledger_repository.dart';
import 'package:tolate/data/repositories/review_repository.dart';
import 'package:tolate/data/repositories/shifting_service_repository.dart';
import 'package:tolate/data/repositories/social_post_repository.dart';
import 'package:tolate/data/repositories/tenancy_repository.dart';
import 'package:tolate/features/feed/presentation/home_feed_screen.dart';
import 'package:tolate/features/interactions/presentation/rent_agreement_screen.dart';
import 'package:tolate/features/properties/presentation/compare_properties_screen.dart';
import 'package:tolate/features/properties/presentation/property_details_screen.dart';
import 'package:tolate/features/services/presentation/kindergarten_hub_screen.dart';
import 'package:tolate/features/services/presentation/shifting_services_screen.dart';
import 'package:tolate/features/services/presentation/wifi_isp_hub_screen.dart';

class _LoggedInAuthRepo extends AuthRepository {
  final UserModel _user;
  _LoggedInAuthRepo(this._user);

  @override
  UserModel? get currentUser => _user;

  @override
  bool get isAuthenticated => true;
}

PropertyListingModel _makeListing(String id, String title, double price) {
  final now = DateTime.now();
  return PropertyListingModel(
    id: id,
    ownerUserId: 'owner_99',
    ownerDisplayName: 'রফিকুল ইসলাম',
    propertyIntent: PropertyIntent.flatRent,
    title: title,
    description: 'দক্ষিণমুখী ৩ বেডরুম আধুনিক ফ্ল্যাট, ২৪ ঘণ্টা পানি ও গ্যাস সংযোগ আছে।',
    division: 'রাজশাহী',
    district: 'রাজশাহী',
    upazilaThana: 'বোয়ালিয়া',
    area: 'উপশহর',
    addressText: 'রোড ৫, সেক্টর ২',
    price: price,
    isPriceNegotiable: true,
    bedrooms: 3,
    bathrooms: 2,
    balconies: 2,
    areaSqFt: 1250,
    floorNumber: 3,
    totalBuildingFloors: 6,
    gasType: 'লাইন গ্যাস',
    tenantPreference: 'ফ্যামিলি',
    availableFromMonth: 'তাৎক্ষণিক',
    contactPhone: '01712345678',
    amenities: const ['লিফট (Lift)', 'জেনারেটর (Generator)', 'গ্যাস লাইন (Gas)'],
    status: ListingStatus.published,
    verificationBadges: const [VerificationBadgeType.phoneVerified],
    lastConfirmedAt: now,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildApp({
    required Widget child,
    PropertyRepository? propertyRepo,
    SocialPostRepository? socialRepo,
    ShiftingServiceRepository? shiftingRepo,
    CommunityHubRepository? communityRepo,
    SettingsPreferencesService? settingsPrefs,
  }) {
    final aiConfig = AiConfigService();
    final loggedInUser = UserModel(
      id: 'qa_user_1',
      displayName: 'তানভীর আহমেদ',
      phoneNumber: '+8801711000111',
      isPhoneVerified: true,
      roles: const [UserRole.tenant],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthRepository>(create: (_) => _LoggedInAuthRepo(loggedInUser)),
        ChangeNotifierProvider(create: (_) => LocationRepository()),
        ChangeNotifierProvider<PropertyRepository>.value(value: propertyRepo ?? PropertyRepository()),
        ChangeNotifierProvider(create: (_) => ReviewRepository()),
        ChangeNotifierProvider(create: (_) => TenancyRepository()),
        ChangeNotifierProvider(create: (_) => RentLedgerRepository()),
        ChangeNotifierProvider(create: (_) => ReferralRepository()),
        ChangeNotifierProvider<ShiftingServiceRepository>.value(
          value: shiftingRepo ?? ShiftingServiceRepository(),
        ),
        ChangeNotifierProvider<SocialPostRepository>.value(
          value: socialRepo ?? SocialPostRepository(),
        ),
        ChangeNotifierProvider<CommunityHubRepository>.value(
          value: communityRepo ?? CommunityHubRepository(),
        ),
        ChangeNotifierProvider(create: (_) => InteractionRepository()),
        ChangeNotifierProvider(create: (_) => PushNotificationService()),
        ChangeNotifierProvider.value(value: aiConfig),
        ChangeNotifierProvider<SettingsPreferencesService>.value(
          value: settingsPrefs ?? SettingsPreferencesService(),
        ),
        ChangeNotifierProvider(create: (_) => SpeechInputService(aiConfig: aiConfig)),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: child,
      ),
    );
  }

  Future<void> runWithOverflowTrap(
    WidgetTester tester,
    Future<void> Function() body,
  ) async {
    final errors = <FlutterErrorDetails>[];
    final prevHandler = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details);

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;

    try {
      await body();
    } finally {
      FlutterError.onError = prevHandler;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    }

    final overflows = errors
        .where((e) => e.exceptionAsString().contains('overflowed') || e.exceptionAsString().contains('RenderFlex'))
        .toList();
    expect(
      overflows,
      isEmpty,
      reason: 'Overflow detected during user journey:\n${overflows.map((e) => e.exceptionAsString()).join("\n")}',
    );
  }

  group('End-to-End Interactive User QA (360x640 phone)', () {
    testWidgets('1. User likes, saves, comments with @mention, and views post (eye count)', (tester) async {
      await runWithOverflowTrap(tester, () async {
        final propRepo = PropertyRepository();
        final socialRepo = SocialPostRepository();
        await propRepo.createListing(_makeListing('qa_l1', 'উপশহর ৩ বেড ফ্ল্যাট', 15000));

        await tester.pumpWidget(
          buildApp(
            propertyRepo: propRepo,
            socialRepo: socialRepo,
            child: const HomeFeedScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Scroll down to card footer like a real user
        await tester.ensureVisible(find.text('লাইক'));
        await tester.pumpAndSettle();

        // Eye icon + initial viewCount 0 visible
        expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
        expect(find.text('0'), findsOneWidget);

        // Tap Like
        await tester.tap(find.text('লাইক'));
        await tester.pumpAndSettle();
        expect(socialRepo.getLikeCount('qa_l1'), 1);
        expect(find.text('1'), findsOneWidget);

        // Tap Save/Favorite
        await tester.tap(find.text('সেভ'));
        await tester.pumpAndSettle();
        expect(propRepo.isFavorite('qa_l1'), isTrue);
        expect(find.text('সেভড'), findsOneWidget);

        // Tap Comment -> open PostCommentsSheet -> type @mention -> send
        await tester.tap(find.text('কমেন্ট'));
        await tester.pumpAndSettle();
        expect(find.text('কমেন্টসমূহ (0)'), findsOneWidget);

        await tester.enterText(find.byType(TextField).last, '@রফিকুল_ইসলাম দারুণ বাসা!');
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.send_rounded));
        await tester.pumpAndSettle();

        expect(socialRepo.getCommentCount('qa_l1'), 1);
        expect(socialRepo.getComments('qa_l1').first.mentionedNames, contains('রফিকুল_ইসলাম'));
        expect(find.text('কমেন্টসমূহ (1)'), findsOneWidget);

        // Close sheet and open PropertyDetailsScreen -> viewCount increments to 1
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          buildApp(
            propertyRepo: propRepo,
            socialRepo: socialRepo,
            child: const PropertyDetailsScreen(listingId: 'qa_l1'),
          ),
        );
        await tester.pumpAndSettle();
        expect(propRepo.getListingById('qa_l1')!.viewCount, 1);
        expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
      });
    });

    testWidgets('2. User rates Shifting Van & Labor Group across 4 criteria', (tester) async {
      await runWithOverflowTrap(tester, () async {
        final shiftRepo = ShiftingServiceRepository();
        await shiftRepo.addServiceAd(
          providerName: 'পদ্মা পিকআপ ও শিফটিং গ্রুপ',
          serviceType: 'পিকআপ ভ্যান',
          city: 'রাজশাহী',
          phoneNumber: '01711223344',
          description: 'অভিজ্ঞ ৫ জনের লেবার টিমসহ নিরাপদ বাসা বদল।',
          priceHint: 'শহরের ভেতর ১,৫০০৳ থেকে',
        );

        await tester.pumpWidget(
          buildApp(
            shiftingRepo: shiftRepo,
            child: const ShiftingServicesScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('পদ্মা পিকআপ ও শিফটিং গ্রুপ'), findsOneWidget);
        await tester.tap(find.text('রেটিং দিন'));
        await tester.pumpAndSettle();

        // Fill review comment inside dialog and submit
        await tester.enterText(find.byType(TextField).last, 'খুব যত্ন করে সব ফার্নিচার নামিয়ে দিয়েছে');
        await tester.tap(find.text('রেটিং জমা দিন'));
        await tester.pumpAndSettle();

        expect(shiftRepo.ads.first.ratings.length, 1);
        expect(find.text('5.0 / 5.0'), findsOneWidget);
        expect(find.textContaining('মালামাল যত্ন: 5.0★'), findsOneWidget);
      });
    });

    testWidgets('3. Parent adds local Kindergarten and posts Pros & Cons review', (tester) async {
      await runWithOverflowTrap(tester, () async {
        final communityRepo = CommunityHubRepository();
        await tester.pumpWidget(
          buildApp(
            communityRepo: communityRepo,
            child: const KindergartenHubScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Add kindergarten
        await tester.tap(find.text('স্কুল যুক্ত করুন'));
        await tester.pumpAndSettle();
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(1), 'সানশাইন কিন্ডারগার্টেন');
        await tester.enterText(fields.at(2), 'রাজশাহী');
        await tester.enterText(fields.at(3), 'উপশহর');
        await tester.tap(find.text('যুক্ত করুন'));
        await tester.pumpAndSettle();

        expect(communityRepo.kindergartens.length, 1);
        expect(find.text('সানশাইন কিন্ডারগার্টেন'), findsOneWidget);

        // Add Pros/Cons review
        await tester.tap(find.text('ভালো/মন্দ লিখুন'));
        await tester.pumpAndSettle();
        final reviewFields = find.byType(TextField);
        await tester.enterText(reviewFields.at(1), 'শিক্ষকরা খুবই যত্নশীল');
        await tester.enterText(reviewFields.at(2), 'খেলার মাঠ একটু ছোট');
        await tester.tap(find.text('রিভিউ দিন'));
        await tester.pumpAndSettle();

        expect(communityRepo.kindergartens.first.reviews.length, 1);
        expect(find.textContaining('শিক্ষকরা খুবই যত্নশীল'), findsOneWidget);
        expect(find.textContaining('খেলার মাঠ একটু ছোট'), findsOneWidget);
      });
    });

    testWidgets('4. WiFi/ISP opens provider account and user rates Speed, Support & Value', (tester) async {
      await runWithOverflowTrap(tester, () async {
        final communityRepo = CommunityHubRepository();
        await tester.pumpWidget(
          buildApp(
            communityRepo: communityRepo,
            child: const WifiIspHubScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Register ISP
        await tester.tap(find.text('WiFi অ্যাকাউন্ট খুলুন').first);
        await tester.pumpAndSettle();
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(1), 'রাজশাহী ফাইবার নেট');
        await tester.enterText(fields.at(2), 'রাজশাহী');
        await tester.enterText(fields.at(3), 'উপশহর ও সাহেব বাজার');
        await tester.enterText(fields.at(4), '১৫ Mbps — ৬০০৳');
        await tester.enterText(fields.at(5), '01811223344');
        await tester.tap(find.text('অ্যাকাউন্ট খুলুন'));
        await tester.pumpAndSettle();

        expect(communityRepo.wifiProviders.length, 1);
        expect(find.text('রাজশাহী ফাইবার নেট'), findsOneWidget);

        // Rate ISP
        await tester.tap(find.text('রেটিং দিন'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'রাতের বেলাও স্পিড ভালো থাকে');
        await tester.tap(find.text('রেটিং জমা দিন'));
        await tester.pumpAndSettle();

        expect(communityRepo.wifiProviders.first.reviews.length, 1);
        expect(find.textContaining('গতি: 4.5★'), findsOneWidget);
        expect(find.textContaining('সাপোর্ট: 4.5★'), findsOneWidget);
      });
    });

    testWidgets('5. Compare 3 populated flats & generate Rent Agreement with zero overflow', (tester) async {
      await runWithOverflowTrap(tester, () async {
        final propRepo = PropertyRepository();
        for (var i = 1; i <= 3; i++) {
          await propRepo.createListing(_makeListing('c$i', 'ফ্ল্যাট $i উপশহর', 12000.0 + i * 2000));
          propRepo.toggleCompare('c$i');
        }

        await tester.pumpWidget(
          buildApp(
            propertyRepo: propRepo,
            child: const ComparePropertiesScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('ফ্ল্যাট 1 উপশহর'), findsOneWidget);
        expect(find.text('ফ্ল্যাট 3 উপশহর'), findsOneWidget);

        await tester.pumpWidget(
          buildApp(child: const RentAgreementScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('বাড়ি ভাড়া নিয়ন্ত্রণ আইন, ১৯৯১'), findsOneWidget);
      });
    });
  });
}
