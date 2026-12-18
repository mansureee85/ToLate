import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tolate/app/app_theme.dart';
import 'package:tolate/core/constants/property_enums.dart';
import 'package:tolate/core/services/ai_config_service.dart';
import 'package:tolate/core/services/settings_preferences_service.dart';
import 'package:tolate/core/speech/speech_input_service.dart';
import 'package:tolate/data/models/building_model.dart';
import 'package:tolate/data/models/property_listing_model.dart';
import 'package:tolate/data/repositories/admin_repository.dart';
import 'package:tolate/data/repositories/auth_repository.dart';
import 'package:tolate/data/repositories/community_hub_repository.dart';
import 'package:tolate/data/repositories/family_finance_repository.dart';
import 'package:tolate/data/repositories/interaction_repository.dart';
import 'package:tolate/data/repositories/location_repository.dart';
import 'package:tolate/data/repositories/mess_meal_repository.dart';
import 'package:tolate/data/repositories/property_repository.dart';
import 'package:tolate/data/repositories/referral_repository.dart';
import 'package:tolate/data/repositories/rent_ledger_repository.dart';
import 'package:tolate/data/repositories/review_repository.dart';
import 'package:tolate/data/repositories/shifting_service_repository.dart';
import 'package:tolate/data/repositories/social_post_repository.dart';
import 'package:tolate/data/repositories/tenancy_repository.dart';
import 'package:tolate/features/auth/presentation/login_phone_screen.dart';
import 'package:tolate/features/auth/presentation/onboarding_screen.dart';
import 'package:tolate/features/feed/presentation/home_feed_screen.dart';
import 'package:tolate/features/feed/presentation/widgets/property_feed_card.dart';
import 'package:tolate/features/interactions/presentation/chat_screen.dart';
import 'package:tolate/features/interactions/presentation/inbox_screen.dart';
import 'package:tolate/features/interactions/presentation/notifications_screen.dart';
import 'package:tolate/features/interactions/presentation/rent_agreement_screen.dart';
import 'package:tolate/features/interactions/presentation/rent_ledger_screen.dart';
import 'package:tolate/features/properties/presentation/compare_properties_screen.dart';
import 'package:tolate/features/profile/presentation/edit_profile_screen.dart';
import 'package:tolate/features/profile/presentation/nid_verification_sheet.dart';
import 'package:tolate/features/profile/presentation/profile_screen.dart';
import 'package:tolate/features/profile/presentation/referral_screen.dart';
import 'package:tolate/features/profile/presentation/settings_privacy_screen.dart';
import 'package:tolate/features/profile/presentation/verify_phone_screen.dart';
import 'package:tolate/features/properties/presentation/building_setup_screen.dart';
import 'package:tolate/features/properties/presentation/my_buildings_screen.dart';
import 'package:tolate/features/properties/presentation/property_details_screen.dart';
import 'package:tolate/features/properties/presentation/property_wizard_start_screen.dart';
import 'package:tolate/features/properties/presentation/widgets/quick_rent_from_building_sheet.dart';
import 'package:tolate/features/properties/presentation/widgets/tolet_poster_sheet.dart';
import 'package:tolate/features/reviews/presentation/listing_reviews_sheet.dart';
import 'package:tolate/features/reviews/presentation/write_review_sheet.dart';
import 'package:tolate/features/search/presentation/saved_searches_screen.dart';
import 'package:tolate/features/search/presentation/search_wizard_screen.dart';
import 'package:tolate/features/services/presentation/family_finance_screen.dart';
import 'package:tolate/features/services/presentation/widgets/family_credit_cards_tab.dart';
import 'package:tolate/features/services/presentation/widgets/family_transaction_entry_sheet.dart';
import 'package:tolate/features/services/presentation/widgets/family_voice_smart_entry_sheet.dart';
import 'package:tolate/features/services/presentation/kindergarten_hub_screen.dart';
import 'package:tolate/features/services/presentation/mess_meal_manager_screen.dart';
import 'package:tolate/features/services/presentation/shifting_services_screen.dart';
import 'package:tolate/features/services/presentation/wifi_isp_hub_screen.dart';

Widget _wrapWithProviders(
  Widget child, {
  PropertyRepository? propertyRepo,
  AuthRepository? authRepo,
  InteractionRepository? interactionRepo,
  MessMealRepository? messRepo,
  FamilyFinanceRepository? familyRepo,
  CommunityHubRepository? communityRepo,
}) {
  final aiConfig = AiConfigService();
  final pRepo = propertyRepo ?? PropertyRepository();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => authRepo ?? AuthRepository()),
      ChangeNotifierProvider(create: (_) => LocationRepository()),
      ChangeNotifierProvider.value(value: pRepo),
      ChangeNotifierProvider(create: (_) => ReviewRepository()),
      ChangeNotifierProvider(create: (_) => TenancyRepository()),
      ChangeNotifierProvider(create: (_) => RentLedgerRepository()),
      ChangeNotifierProvider(create: (_) => ReferralRepository()),
      ChangeNotifierProvider(create: (_) => ShiftingServiceRepository()),
      ChangeNotifierProvider(create: (_) => interactionRepo ?? InteractionRepository()),
      ChangeNotifierProvider(create: (_) => AdminRepository(pRepo)),
      ChangeNotifierProvider.value(value: aiConfig),
      ChangeNotifierProvider(create: (_) => SettingsPreferencesService()),
      ChangeNotifierProvider(create: (_) => SocialPostRepository()),
      ChangeNotifierProvider.value(value: communityRepo ?? CommunityHubRepository()),
      ChangeNotifierProvider.value(value: messRepo ?? MessMealRepository()),
      ChangeNotifierProvider.value(value: familyRepo ?? FamilyFinanceRepository()),
      ChangeNotifierProvider(create: (_) => SpeechInputService(aiConfig: aiConfig)),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

PropertyListingModel _sampleListing() {
  final now = DateTime.now();
  return PropertyListingModel(
    id: 'audit_listing_1',
    ownerUserId: 'owner_1',
    ownerDisplayName: 'মোঃ রফিকুল ইসলাম চৌধুরী',
    propertyIntent: PropertyIntent.messSeat,
    title: 'রাজশাহী বিশ্ববিদ্যালয়ের পাশে আধুনিক ছাত্র মেস সিট ভাড়া',
    description: '২৪ ঘণ্টা পানি, হাই-স্পিড ওয়াইফাই, নিরিবিলি পড়াশোনার পরিবেশ ও সিসিটিভি নিরাপত্তা।',
    division: 'রাজশাহী',
    district: 'রাজশাহী',
    upazilaThana: 'মতিহার',
    area: 'কাজলা / বিনোদপুর গেট',
    addressText: 'হোল্ডিং ১২, কাজলা',
    price: 3500,
    isPriceNegotiable: true,
    floorNumber: 3,
    tenantPreference: 'ছাত্র / পুরুষ মেস',
    availableFromMonth: 'তাৎক্ষণিক',
    messRoomType: '২ সিটের রুম',
    availableSeats: 2,
    mealSystem: 'মিল সিস্টেম আছে (খাবার বিল আলাদা)',
    utilityBilling: 'বিদ্যুৎ/WiFi/বুয়া বিল আলাদা',
    contactPhone: '01712345678',
    googleMapsUrl: 'https://maps.google.com/?q=24.3745,88.6042',
    isDirectOwner: true,
    isFeatured: true,
    amenities: const ['হাই-স্পিড WiFi', 'খাবার রান্নার বুয়া', 'বিশুদ্ধ ফিল্টার পানি'],
    status: ListingStatus.published,
    verificationBadges: const [VerificationBadgeType.phoneVerified],
    lastConfirmedAt: now,
    publishedAt: now,
    createdAt: now,
    updatedAt: now,
  );
}

Future<void> _pumpAtNarrowPhone(
  WidgetTester tester,
  Widget widget, {
  Size size = const Size(360, 640),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final errors = <FlutterErrorDetails>[];
  final oldHandler = FlutterError.onError;
  FlutterError.onError = (details) {
    errors.add(details);
  };

  try {
    await tester.pumpWidget(widget);
    await tester.pump(const Duration(milliseconds: 200));
  } finally {
    FlutterError.onError = oldHandler;
  }

  final overflowErrors = errors.where(
    (e) => e.exceptionAsString().contains('overflowed'),
  );
  expect(
    overflowErrors,
    isEmpty,
    reason: overflowErrors.map((e) => e.exceptionAsString()).join('\n'),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Narrow Phone (360x640) Zero-Overflow Screen Audit', () {
    testWidgets('HomeFeedScreen + PropertyFeedCard (with featured mess listing)', (tester) async {
      final repo = PropertyRepository();
      final listing = _sampleListing();
      await repo.createListing(listing);

      await _pumpAtNarrowPhone(
        tester,
        _wrapWithProviders(const HomeFeedScreen(), propertyRepo: repo),
      );
      await _pumpAtNarrowPhone(
        tester,
        _wrapWithProviders(
          Scaffold(
            body: SingleChildScrollView(
              child: PropertyFeedCard(
                listing: listing,
                onTap: () {},
                onFavoriteToggle: () {},
              ),
            ),
          ),
          propertyRepo: repo,
        ),
        size: const Size(320, 568),
      );
    });

    testWidgets('PropertyDetailsScreen & ToLetPosterSheet', (tester) async {
      final repo = PropertyRepository();
      final listing = _sampleListing();
      await repo.createListing(listing);

      await _pumpAtNarrowPhone(
        tester,
        _wrapWithProviders(
          PropertyDetailsScreen(listingId: listing.id),
          propertyRepo: repo,
        ),
      );

      await _pumpAtNarrowPhone(
        tester,
        _wrapWithProviders(
          Scaffold(body: ToLetPosterSheet(listing: listing)),
          propertyRepo: repo,
        ),
      );
    });

    testWidgets('Auth, Onboarding, VerifyPhone & Settings screens', (tester) async {
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const OnboardingScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const LoginPhoneScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const VerifyPhoneScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const SettingsPrivacyScreen()));
    });

    testWidgets('Profile, EditProfile, NidVerificationSheet & ReferralScreen', (tester) async {
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const ProfileScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const EditProfileScreen()));
      await _pumpAtNarrowPhone(
        tester,
        _wrapWithProviders(const Scaffold(body: NidVerificationSheet())),
      );
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const ReferralScreen()));
    });

    testWidgets('SearchWizard, SavedSearches, ShiftingServices & PropertyWizard', (tester) async {
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const SearchWizardScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const SavedSearchesScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const ShiftingServicesScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const KindergartenHubScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const WifiIspHubScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const MessMealManagerScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const FamilyFinanceScreen()));
      await _pumpAtNarrowPhone(
        tester,
        _wrapWithProviders(const Scaffold(body: FamilyCreditCardsTab())),
      );
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const PropertyWizardStartScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const MyBuildingsScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const BuildingSetupScreen()));
      final now = DateTime.now();
      await _pumpAtNarrowPhone(
        tester,
        _wrapWithProviders(
          Scaffold(
            body: QuickRentFromBuildingSheet(
              building: BuildingModel(
                id: 'b_audit_1',
                ownerUserId: 'o1',
                buildingName: 'স্বপ্ননীড় আবাসিক ভবন',
                division: 'রাজশাহী',
                district: 'রাজশাহী',
                upazilaThana: 'বোয়ালিয়া',
                area: 'সাহেব বাজার',
                addressText: 'রোড ৪',
                totalFloors: 6,
                createdAt: now,
                updatedAt: now,
              ),
            ),
          ),
        ),
      );
    });

    testWidgets('Notifications, Inbox, Chat, RentLedger, ReviewsSheet & WriteReviewSheet', (tester) async {
      final listing = _sampleListing();
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const NotificationsScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const InboxScreen()));
      await _pumpAtNarrowPhone(
        tester,
        _wrapWithProviders(const ChatScreen(conversationId: 'c1')),
      );
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const RentLedgerScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const RentAgreementScreen()));
      await _pumpAtNarrowPhone(tester, _wrapWithProviders(const ComparePropertiesScreen()));
      await _pumpAtNarrowPhone(
        tester,
        _wrapWithProviders(Scaffold(body: ListingReviewsSheet(listing: listing))),
      );
      await _pumpAtNarrowPhone(
        tester,
        _wrapWithProviders(const Scaffold(body: WriteReviewSheet())),
      );
    });

    testWidgets('Live language switch toggles UI between Bangla and English instantly', (tester) async {
      final prefs = SettingsPreferencesService();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthRepository()),
            ChangeNotifierProvider.value(value: prefs),
          ],
          child: const MaterialApp(home: SettingsPrivacyScreen()),
        ),
      );

      expect(find.text('সেটিংস ও নিরাপত্তা'), findsOneWidget);

      await prefs.setLanguage('en');
      await tester.pumpAndSettle();
      expect(find.text('Settings & Security'), findsOneWidget);
      expect(find.text('Notification Preferences'), findsOneWidget);

      await prefs.setLanguage('bn');
      await tester.pumpAndSettle();
      expect(find.text('সেটিংস ও নিরাপত্তা'), findsOneWidget);
    });

    testWidgets('Populated MessMealManager & FamilyFinance (all 5 tabs incl. Credit Cards) at 360x640 and 320x568', (tester) async {
      // Populate MessMealRepository with long Bengali names
      final messRepo = MessMealRepository();
      final b1 = await messRepo.addBoarder(
        name: 'মোঃ তানভীর আহমেদ চৌধুরী (রুম ৩০২)',
        fixedMonthlyCost: 650,
      );
      final b2 = await messRepo.addBoarder(
        name: 'আব্দুর রহিম ইসলাম (রুম ৩০৪)',
        fixedMonthlyCost: 500,
      );
      await messRepo.addMealEntry(boarderId: b1.id, mealCount: 24.5);
      await messRepo.addMealEntry(boarderId: b2.id, mealCount: 31.0);
      await messRepo.addBazar(buyerName: b1.name, amount: 4250, itemsNote: 'চাল, ডাল, মুরগি, তেল ও কাঁচাবাজার');
      await messRepo.addDeposit(boarderId: b1.id, amount: 3000);
      await messRepo.addDeposit(boarderId: b2.id, amount: 1800);

      // Populate FamilyFinanceRepository with Transactions, Credit Cards, Budgets, Loans, Reminders
      final famRepo = FamilyFinanceRepository();
      await famRepo.addTransaction(
        isIncome: true,
        category: 'বেতন (Salary)',
        amount: 65000,
        note: 'মাসিক অফিসের বেতন ও বোনাস',
      );
      await famRepo.addTransaction(
        isIncome: false,
        category: 'বাজার ও খাবার',
        amount: 14500,
        note: 'মাসিক কাঁচাবাজার ও সুপারশপ',
        paidBy: 'বিকাশ (bKash)',
        forWhom: 'পরিবার (Family)',
        item: 'মিনিকেট চাল ও মাছ',
        quantity: 25,
        unit: 'কেজি',
        eventName: 'মাসিক বাজার',
      );
      await famRepo.setCategoryBudget('বাজার ও খাবার', 12000);
      await famRepo.addLoan(
        personName: 'মোঃ কামাল হোসেন (অফিস সহকর্মী)',
        amount: 8500,
        isPayable: true,
        note: 'জরুরি চিকিৎসার জন্য নেওয়া ধার',
      );
      await famRepo.addBillReminder(
        title: 'সন্তানের স্কুল ফি ও প্রাইভেট বেতন',
        amount: 4500,
        dueDayOfMonth: 10,
      );
      final card = await famRepo.addCreditCard(
        name: 'BRAC Bank Platinum Visa Credit Card',
        creditLimit: 150000,
        openingOutstanding: 12000,
        statementDay: 15,
        dueDay: 30,
      );
      await famRepo.recordCardTransaction(
        cardId: card.id,
        type: CreditCardTxType.purchase,
        amount: 18500,
        note: 'স্বপ্ন সুপারশপ ও বাচ্চার পোশাক কেনাকাটা',
      );
      await famRepo.recordCardTransaction(
        cardId: card.id,
        type: CreditCardTxType.cashAdvance,
        amount: 5000,
        note: 'জরুরি ক্যাশ উত্তোলন',
      );
      await famRepo.recordCardTransaction(
        cardId: card.id,
        type: CreditCardTxType.payment,
        amount: 10000,
        note: 'মাসিক আংশিক বিল পরিশোধ',
      );

      for (final size in const [Size(360, 640), Size(320, 568)]) {
        // Mess Meal Manager (all 3 tabs)
        await _pumpAtNarrowPhone(
          tester,
          _wrapWithProviders(const MessMealManagerScreen(), messRepo: messRepo),
          size: size,
        );
        for (final tabLabel in const ['মিল', 'বাজার', 'হিসাব']) {
          final finder = find.text(tabLabel);
          if (finder.evaluate().isNotEmpty) {
            await tester.tap(finder.first);
            await tester.pumpAndSettle();
          }
        }

        // Family Finance (all 6 tabs including Wallets, Credit Cards, Reports & Budget)
        await _pumpAtNarrowPhone(
          tester,
          _wrapWithProviders(const FamilyFinanceScreen(), familyRepo: famRepo),
          size: size,
        );
        for (final tabLabel in const ['ওয়ালেট', 'ক্রেডিট কার্ড', 'বিশ্লেষণ ও বাজেট', 'ঋণ/ধার-দেনা', 'বিল রিমাইন্ডার']) {
          final finder = find.text(tabLabel);
          if (finder.evaluate().isNotEmpty) {
            await tester.ensureVisible(finder.first);
            await tester.pumpAndSettle();
            await tester.tap(finder.first);
            await tester.pumpAndSettle();
          }
        }
        // Paribarik Khoroch Full Expense Entry Screen & All-in-One Voice Smart Entry Sheet
        await _pumpAtNarrowPhone(
          tester,
          _wrapWithProviders(
            const FamilyTransactionEntrySheet(isIncome: false),
            familyRepo: famRepo,
          ),
          size: size,
        );
        await _pumpAtNarrowPhone(
          tester,
          _wrapWithProviders(
            const FamilyTransactionEntrySheet(isIncome: true),
            familyRepo: famRepo,
          ),
          size: size,
        );
        await _pumpAtNarrowPhone(
          tester,
          _wrapWithProviders(
            const Scaffold(body: FamilyVoiceSmartEntrySheet()),
            familyRepo: famRepo,
          ),
          size: size,
        );

        // Populated Credit Cards tab directly + scroll to expand Statement Transactions + open Add Card dialog
        await _pumpAtNarrowPhone(
          tester,
          _wrapWithProviders(const Scaffold(body: FamilyCreditCardsTab()), familyRepo: famRepo),
          size: size,
        );
        final stmtTile = find.textContaining('স্টেটমেন্ট লেনদেন');
        if (stmtTile.evaluate().isNotEmpty) {
          await tester.scrollUntilVisible(stmtTile.first, 200);
          await tester.pumpAndSettle();
          await tester.tap(stmtTile.first);
          await tester.pumpAndSettle();
        }
        final addCardBtn = find.text('নতুন ক্রেডিট কার্ড যুক্ত করুন');
        if (addCardBtn.evaluate().isNotEmpty) {
          await tester.scrollUntilVisible(addCardBtn.first, -200);
          await tester.pumpAndSettle();
          await tester.tap(addCardBtn.first);
          await tester.pumpAndSettle();
          final cancelBtn = find.text('বাতিল');
          if (cancelBtn.evaluate().isNotEmpty) {
            await tester.tap(cancelBtn.first);
            await tester.pumpAndSettle();
          }
        }
      }
    });

    testWidgets('Landscape Phone (760x360) Zero-Overflow Audit across all major screens', (tester) async {
      const landscape = Size(760, 360);
      final repo = PropertyRepository();
      final listing = _sampleListing();
      await repo.createListing(listing);

      final screens = <Widget>[
        const HomeFeedScreen(),
        PropertyDetailsScreen(listingId: listing.id),
        const OnboardingScreen(),
        const LoginPhoneScreen(),
        const VerifyPhoneScreen(),
        const SettingsPrivacyScreen(),
        const ProfileScreen(),
        const EditProfileScreen(),
        const ReferralScreen(),
        const SearchWizardScreen(),
        const SavedSearchesScreen(),
        const ShiftingServicesScreen(),
        const KindergartenHubScreen(),
        const WifiIspHubScreen(),
        const MessMealManagerScreen(),
        const FamilyFinanceScreen(),
        const PropertyWizardStartScreen(),
        const MyBuildingsScreen(),
        const BuildingSetupScreen(),
        const NotificationsScreen(),
        const InboxScreen(),
        const ChatScreen(conversationId: 'c1'),
        const RentLedgerScreen(),
        const RentAgreementScreen(),
        const ComparePropertiesScreen(),
      ];

      for (final screen in screens) {
        await _pumpAtNarrowPhone(
          tester,
          _wrapWithProviders(screen, propertyRepo: repo),
          size: landscape,
        );
      }
    });
  });
}
