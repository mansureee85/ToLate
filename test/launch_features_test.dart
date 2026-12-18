import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tolate/core/constants/property_enums.dart';
import 'package:tolate/core/services/contact_share_helper.dart';
import 'package:tolate/core/services/gemini_nid_verification_service.dart';
import 'package:tolate/core/services/gemini_voice_service.dart';
import 'package:tolate/core/services/push_notification_service.dart';
import 'package:tolate/data/models/property_listing_model.dart';
import 'package:tolate/data/repositories/community_hub_repository.dart';
import 'package:tolate/data/repositories/family_finance_repository.dart';
import 'package:tolate/data/repositories/mess_meal_repository.dart';
import 'package:tolate/data/repositories/property_repository.dart';
import 'package:tolate/data/repositories/referral_repository.dart';
import 'package:tolate/data/repositories/rent_ledger_repository.dart';
import 'package:tolate/data/repositories/shifting_service_repository.dart';
import 'package:tolate/data/repositories/social_post_repository.dart';
import 'package:tolate/features/interactions/presentation/rent_agreement_screen.dart';
import 'package:tolate/features/services/domain/family_voice_parser.dart';
import 'package:tolate/features/properties/presentation/building_setup_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ContactShareHelper', () {
    test('normalizes Bangladesh phone numbers for WhatsApp', () {
      expect(ContactShareHelper.normalizeBdWhatsAppDigits('01712345678'), '8801712345678');
      expect(ContactShareHelper.normalizeBdWhatsAppDigits('+8801812-345678'), '8801812345678');
      expect(ContactShareHelper.normalizeBdWhatsAppDigits('1912345678'), '8801912345678');
    });
  });

  group('RentLedgerRepository', () {
    test('adds monthly rent record with receipt number and toggles Paid/Due', () async {
      final repo = RentLedgerRepository();
      final rec = await repo.addMonthlyRecord(
        connectionId: 'conn_1',
        listingId: 'list_1',
        listingTitle: 'রাজশাহী ২ বেড ফ্ল্যাট',
        ownerUserId: 'owner_1',
        ownerName: 'করিম',
        tenantUserId: 'tenant_1',
        tenantName: 'রহিম',
        monthLabel: 'জানুয়ারি ২০২৬',
        amount: 14000,
        isPaid: false,
      );

      expect(rec.receiptNumber, startsWith('TL-'));
      expect(rec.isPaid, isFalse);

      await repo.togglePaidStatus(rec.id);
      final updated = repo.getRecordsForUser('tenant_1').first;
      expect(updated.isPaid, isTrue);
      expect(updated.paidAt, isNotNull);
    });
  });

  group('PropertyRepository alerts, occupied toggle, and featured sorting', () {
    test('sorts featured listings first and matches saved search alerts', () async {
      final repo = PropertyRepository();
      final now = DateTime.now();

      final normal = PropertyListingModel(
        id: 'l_normal',
        ownerUserId: 'o1',
        propertyIntent: PropertyIntent.flatRent,
        title: 'সাধারণ ফ্ল্যাট',
        description: 'বর্ণনা',
        division: 'রাজশাহী',
        district: 'রাজশাহী',
        upazilaThana: 'বোয়ালিয়া',
        area: 'সাহেব বাজার',
        addressText: 'রোড ১',
        price: 10000,
        tenantPreference: 'ব্যাচেলর',
        status: ListingStatus.published,
        lastConfirmedAt: now,
        createdAt: now,
        updatedAt: now,
      );
      final boosted = PropertyListingModel(
        id: 'l_boost',
        ownerUserId: 'o2',
        propertyIntent: PropertyIntent.flatRent,
        title: 'ফিচার্ড ফ্ল্যাট',
        description: 'বর্ণনা',
        division: 'রাজশাহী',
        district: 'রাজশাহী',
        upazilaThana: 'বোয়ালিয়া',
        area: 'সাহেব বাজার',
        addressText: 'রোড ২',
        price: 11000,
        tenantPreference: 'ফ্যামিলি',
        status: ListingStatus.published,
        lastConfirmedAt: now,
        createdAt: now.subtract(const Duration(hours: 1)),
        updatedAt: now,
      );

      await repo.createListing(normal);
      await repo.createListing(boosted);
      await repo.toggleFeaturedBoost('l_boost');

      final results = repo.searchListings(const PropertySearchFilter());
      expect(results.first.id, 'l_boost');

      await repo.toggleOccupiedOrSold('l_normal');
      expect(repo.getListingById('l_normal')?.isOccupiedOrSold, isTrue);

      final alert = await repo.saveSearchAlert(
        title: 'রাজশাহী সাহেব বাজার',
        intent: PropertyIntent.flatRent,
        district: 'রাজশাহী',
        area: 'সাহেব বাজার',
        maxPrice: 12000,
        tenantPreference: 'ব্যাচেলর',
      );
      final matched = repo.getMatchingListingsForAlert(alert);
      expect(matched.map((e) => e.id), contains('l_normal'));
      expect(matched.map((e) => e.id), isNot(contains('l_boost')));
    });
  });

  group('GeminiNidVerificationService', () {
    test('normalizes Bangla and English digits and verifies matching BD NID JSON', () {
      expect(
        GeminiNidVerificationService.normalizeDigits('১৯৯৫-১২৩৪-৫৬'),
        '1995123456',
      );

      final verified = GeminiNidVerificationService.parseVerificationJson(
        rawText: '''
```json
{
  "isGenuineBdNid": true,
  "extractedName": "Md. Rahim Uddin",
  "extractedNidNumber": "1995123456",
  "confidence": 92,
  "reasonBn": ""
}
```
''',
        enteredNidNumber: '১৯৯৫১২৩৪৫৬',
      );
      expect(verified.isVerified, isTrue);
      expect(verified.nidNumberMatches, isTrue);
      expect(verified.extractedName, 'Md. Rahim Uddin');

      final mismatched = GeminiNidVerificationService.parseVerificationJson(
        rawText: '{"isGenuineBdNid": true, "extractedName": "Test", "extractedNidNumber": "9999999999", "confidence": 90, "reasonBn": ""}',
        enteredNidNumber: '1995123456',
      );
      expect(mismatched.isVerified, isFalse);
      expect(mismatched.nidNumberMatches, isFalse);

      final fakeCard = GeminiNidVerificationService.parseVerificationJson(
        rawText: '{"isGenuineBdNid": false, "extractedName": "", "extractedNidNumber": "", "confidence": 10, "reasonBn": "এটি NID কার্ড নয়"}',
        enteredNidNumber: '1995123456',
      );
      expect(fakeCard.isVerified, isFalse);
      expect(fakeCard.messageBn, 'এটি NID কার্ড নয়');
    });
  });

  group('ReferralRepository & ShiftingServiceRepository', () {
    test('5 invited friends unlocks 1 free boost credit and can be consumed', () async {
      final repo = ReferralRepository();
      for (var i = 1; i <= 4; i++) {
        final unlocked = await repo.recordInvitedFriend('Friend $i');
        expect(unlocked, isFalse);
      }
      expect(repo.freeBoostCredits, 0);
      expect(repo.remainingForNextBoost, 1);

      final fifth = await repo.recordInvitedFriend('Friend 5');
      expect(fifth, isTrue);
      expect(repo.freeBoostCredits, 1);

      final used = await repo.consumeFreeBoostCredit();
      expect(used, isTrue);
      expect(repo.freeBoostCredits, 0);
    });

    test('adds and removes Shifting Service promotional ad', () async {
      final repo = ShiftingServiceRepository();
      final ad = await repo.addServiceAd(
        providerName: 'রাজশাহী পিকআপ সার্ভিস',
        serviceType: 'পিকআপ ভ্যান',
        city: 'রাজশাহী',
        phoneNumber: '01711111111',
        description: 'শহরের যেকোনো জায়গায় বাসা বদল।',
      );
      expect(repo.ads.length, 1);
      expect(repo.ads.first.providerName, 'রাজশাহী পিকআপ সার্ভিস');

      await repo.removeServiceAd(ad.id);
      expect(repo.ads, isEmpty);
    });

    test('parses full building + floor-by-floor flats/rooms from Gemini voice JSON', () {
      final parsed = GeminiVoiceService.parseBuildingSetupJson('''
```json
{
  "buildingName": "স্বপ্ননীড় ভবন",
  "buildingType": "ফ্ল্যাট / অ্যাপার্টমেন্ট ভবন",
  "division": "রাজশাহী",
  "district": "রাজশাহী",
  "upazilaThana": "বোয়ালিয়া",
  "area": "সাহেব বাজার",
  "totalFloors": 6,
  "gasType": "লাইন গ্যাস",
  "contactPhone": "01712345678",
  "amenities": ["লিফট", "গ্যাস লাইন"],
  "units": [
    {
      "floorNumber": 2,
      "unitLabel": "ফ্ল্যাট ২-এ",
      "bedrooms": 3,
      "bathrooms": 2,
      "balconies": 2,
      "defaultRent": 15000
    },
    {
      "floorNumber": 2,
      "unitLabel": "ফ্ল্যাট ২-বি",
      "bedrooms": 2,
      "bathrooms": 1,
      "balconies": 1,
      "defaultRent": 10000
    }
  ]
}
```
''');
      expect(parsed.buildingName, 'স্বপ্ননীড় ভবন');
      expect(parsed.totalFloors, 6);
      expect(parsed.units.length, 2);
      expect(parsed.units.first.bedrooms, 3);
      expect(parsed.units.first.bathrooms, 2);
      expect(parsed.units.first.balconies, 2);
      expect(parsed.units.last.bedrooms, 2);
      expect(parsed.units.last.defaultRent, 10000);
    });

    test('generates identical flats across multiple floors and batch mess rooms with auto floor inference', () {
      final flats = BuildingSetupScreen.generateBatchUnits(
        isMessOrHostel: false,
        selectedFloors: [2, 3, 4, 5],
        rawLabelsInput: 'A, B',
        bedrooms: 3,
        bathrooms: 2,
        balconies: 2,
        areaSqFt: 1200,
        defaultRent: 15000,
      );
      expect(flats.length, 8);
      expect(flats.first.unitLabel, 'ফ্ল্যাট 2-A');
      expect(flats.last.unitLabel, 'ফ্ল্যাট 5-B');
      expect(flats.last.floorNumber, 5);

      final messRooms = BuildingSetupScreen.generateBatchUnits(
        isMessOrHostel: true,
        selectedFloors: [1],
        rawLabelsInput: '101, 102, 203, 305',
        bedrooms: 0,
        bathrooms: 1,
        balconies: 1,
        areaSqFt: 0,
        seatCount: 2,
        defaultRent: 3500,
      );
      expect(messRooms.length, 4);
      expect(messRooms[0].floorNumber, 1);
      expect(messRooms[2].floorNumber, 2);
      expect(messRooms[3].floorNumber, 3);
      expect(messRooms[3].unitLabel, 'রুম 305');
      expect(messRooms[3].seatCount, 2);
    });

    test('Compare properties (max 3), 7-day availability reminder, PushNotificationService & Rent Agreement generator', () async {
      final repo = PropertyRepository();
      final oldDate = DateTime.now().subtract(const Duration(days: 10));
      final now = DateTime.now();

      for (var i = 1; i <= 4; i++) {
        await repo.createListing(
          PropertyListingModel(
            id: 'cmp_$i',
            ownerUserId: 'owner_1',
            propertyIntent: PropertyIntent.flatRent,
            title: 'ফ্ল্যাট $i',
            description: 'বিবরণ $i',
            division: 'রাজশাহী',
            district: 'রাজশাহী',
            upazilaThana: 'বোয়ালিয়া',
            area: 'সাহেব বাজার',
            addressText: 'রোড $i',
            price: 10000.0 + (i * 2000),
            status: ListingStatus.published,
            lastConfirmedAt: i == 1 ? oldDate : now,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      // 1. Compare up to 3 properties
      expect(repo.toggleCompare('cmp_1'), isTrue);
      expect(repo.toggleCompare('cmp_2'), isTrue);
      expect(repo.toggleCompare('cmp_3'), isTrue);
      expect(repo.toggleCompare('cmp_4'), isFalse); // Max 3 enforced
      expect(repo.compareListings.length, 3);

      // 2. 7-Day Availability Reminder
      final needingCheck = repo.getListingsNeedingAvailabilityCheck('owner_1');
      expect(needingCheck.length, 1);
      expect(needingCheck.first.id, 'cmp_1');
      await repo.confirmStillAvailable('cmp_1');
      expect(repo.getListingsNeedingAvailabilityCheck('owner_1'), isEmpty);

      // 3. PushNotificationService
      final push = PushNotificationService();
      await push.subscribeToTopic('area_rajshahi');
      expect(push.subscribedTopics.contains('area_rajshahi'), isTrue);
      await push.pushAlert(
        titleBn: 'নতুন বাসা পাওয়া গেছে',
        titleEn: 'New home found',
        bodyBn: 'সাহেব বাজারে নতুন ফ্ল্যাট',
        bodyEn: 'New flat in Shaheb Bazar',
        category: 'search_alert',
      );
      expect(push.unreadCount, 1);
      await push.markAllRead();
      expect(push.unreadCount, 0);

      // 4. Rent Agreement Generator (Bangla & English)
      final bnAgreement = RentAgreementScreen.generateAgreementText(
        isEnglish: false,
        landlordName: 'মো. করিম',
        landlordPhone: '01711111111',
        tenantName: 'তানভীর',
        tenantPhone: '01811111111',
        tenantNid: '1995123456',
        propertyAddress: 'মিরপুর ১০, ঢাকা',
        flatUnit: 'ফ্ল্যাট ৩-বি',
        monthlyRent: '15000',
        advanceDeposit: '30000',
        noticeMonths: 2,
        startDate: '01/01/2027',
        utilitiesNote: 'বিদ্যুৎ আলাদা',
      );
      expect(bnAgreement, contains('বাড়ি ভাড়া নিয়ন্ত্রণ আইন, ১৯৯১'));
      expect(bnAgreement, contains('মো. করিম'));

      final enAgreement = RentAgreementScreen.generateAgreementText(
        isEnglish: true,
        landlordName: 'Md. Karim',
        landlordPhone: '01711111111',
        tenantName: 'Tanvir',
        tenantPhone: '01811111111',
        tenantNid: '1995123456',
        propertyAddress: 'Mirpur 10, Dhaka',
        flatUnit: 'Flat 3B',
        monthlyRent: '15000',
        advanceDeposit: '30000',
        noticeMonths: 2,
        startDate: '01/01/2027',
        utilitiesNote: 'Electricity separate',
      );
      expect(enAgreement, contains('Premises Rent Control Act, 1991'));
      expect(enAgreement, contains('Md. Karim'));
    });

    test('Social post likes, viewCount, @mention comments, shifting crew 4-criteria rating, kindergartens & WiFi ISP hub', () async {
      // 1. Likes, @mentions & viewCount
      final social = SocialPostRepository();
      expect(await social.toggleLike('post_1', 'u1'), isTrue);
      expect(social.getLikeCount('post_1'), 1);
      final c = await social.addComment(
        targetId: 'post_1',
        authorUserId: 'u1',
        authorName: 'তানভীর',
        text: 'এই বাসাটা ভালো @রহিম @Karim_BD দেখো!',
      );
      expect(c.mentionedNames, containsAll(['রহিম', 'Karim_BD']));
      expect(social.getCommentCount('post_1'), 1);

      final propRepo = PropertyRepository();
      final now = DateTime.now();
      await propRepo.createListing(
        PropertyListingModel(
          id: 'post_1',
          ownerUserId: 'o1',
          propertyIntent: PropertyIntent.flatRent,
          title: '৩ রুম ফ্ল্যাট',
          description: 'বিবরণ',
          division: 'রাজশাহী',
          district: 'রাজশাহী',
          upazilaThana: 'বোয়ালিয়া',
          area: 'উপশহর',
          addressText: 'রোড ১',
          price: 14000,
          status: ListingStatus.published,
          lastConfirmedAt: now,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await propRepo.incrementViewCount('post_1');
      await propRepo.incrementViewCount('post_1');
      expect(propRepo.getListingById('post_1')!.viewCount, 2);

      // 2. Shifting Van Crew 4-criteria rating
      final shiftRepo = ShiftingServiceRepository();
      final van = await shiftRepo.addServiceAd(
        providerName: 'রাজশাহী সেফ শিফটিং টিম',
        serviceType: 'পিকআপ ভ্যান',
        city: 'রাজশাহী',
        phoneNumber: '01711000000',
        description: 'দক্ষ লেবার গ্রুপসহ ভ্যান',
      );
      await shiftRepo.addCrewRating(
        serviceAdId: van.id,
        authorUserId: 'u1',
        authorName: 'তানভীর',
        behaviorRating: 5.0,
        carefulHandlingRating: 4.5,
        punctualityRating: 4.5,
        fairPricingRating: 4.0,
        comment: 'খুব যত্ন করে ফার্নিচার নামিয়েছে',
      );
      expect(shiftRepo.ads.first.overallRating, 4.5);
      expect(shiftRepo.ads.first.avgCarefulHandling, 4.5);

      // 3. Kindergarten Hub & WiFi/ISP Hub
      final community = CommunityHubRepository();
      final kg = await community.addKindergarten(
        name: 'সানশাইন কিন্ডারগার্টেন',
        district: 'রাজশাহী',
        area: 'উপশহর',
        addedByUserId: 'u1',
      );
      await community.addKindergartenReview(
        kindergartenId: kg.id,
        authorUserId: 'u1',
        authorName: 'তানভীর',
        rating: 4.5,
        pros: 'শিক্ষকরা খুব যত্নশীল',
        cons: 'মাঠ একটু ছোট',
      );
      expect(community.kindergartens.first.averageRating, 4.5);

      final isp = await community.registerWifiProvider(
        ownerUserId: 'isp_1',
        companyName: 'পদ্মা নেট',
        district: 'রাজশাহী',
        coverageArea: 'উপশহর',
        packageSummary: '15 Mbps - ৳600',
        phoneNumber: '01811000000',
      );
      await community.addWifiReview(
        providerId: isp.id,
        authorUserId: 'u1',
        authorName: 'তানভীর',
        speedRating: 5.0,
        supportRating: 4.5,
        valueRating: 4.5,
        comment: 'দ্রুত সাপোর্ট পাওয়া যায়',
      );
      expect(community.wifiProviders.first.avgSpeed, 5.0);
      expect(community.wifiProviders.first.avgSupport, 4.5);
    });

    test('MessMealRepository computes auto meal rate & boarder refund/due accurately, and FamilyFinanceRepository tracks balance, budgets, loans & reminders', () async {
      // 1. Mess Meal Manager math
      final mess = MessMealRepository();
      final b1 = await mess.addBoarder(name: 'তানভীর', fixedMonthlyCost: 500);
      final b2 = await mess.addBoarder(name: 'রহিম', fixedMonthlyCost: 500);
      await mess.addMealEntry(boarderId: b1.id, mealCount: 20);
      await mess.addMealEntry(boarderId: b2.id, mealCount: 30);
      await mess.addBazar(buyerName: 'রহিম', amount: 2500, itemsNote: 'চাল ও মুরগি');
      await mess.addDeposit(boarderId: b1.id, amount: 2000);
      await mess.addDeposit(boarderId: b2.id, amount: 1500);

      // Meal rate = 2500 / 50 = 50.0
      expect(mess.mealRate, 50.0);
      final s1 = mess.boarderSummaries.firstWhere((s) => s.boarder.id == b1.id);
      final s2 = mess.boarderSummaries.firstWhere((s) => s.boarder.id == b2.id);
      // b1: 20*50 + 500 = 1500 payable, 2000 paid -> +500 refund
      expect(s1.netBalance, 500.0);
      // b2: 30*50 + 500 = 2000 payable, 1500 paid -> -500 due
      expect(s2.netBalance, -500.0);
      expect(mess.generateWhatsAppReport(), contains('মিল রেট: ৳50.00'));

      // 2. Family Finance (Paribarik Khoroch) math
      final fam = FamilyFinanceRepository();
      await fam.addTransaction(isIncome: true, category: 'বেতন (Salary)', amount: 40000, note: 'মাসিক বেতন');
      await fam.addTransaction(isIncome: false, category: 'বাজার ও খাবার', amount: 12000, note: 'মাসিক বাজার');
      await fam.setCategoryBudget('বাজার ও খাবার', 10000);
      await fam.addLoan(personName: 'কামাল', amount: 3000, isPayable: true, note: 'ধার');
      await fam.addBillReminder(title: 'স্কুল ফি', amount: 2500, dueDayOfMonth: 10);

      expect(fam.netBalance, 28000.0);
      expect(fam.spentForCategory('বাজার ও খাবার'), 12000.0);
      expect(fam.totalPayableLoans, 3000.0);
      await fam.toggleLoanSettled(fam.loans.first.id);
      expect(fam.totalPayableLoans, 0.0);
      expect(fam.reminders.length, 1);

      // 3. Family Credit Cards & FIFO Billing Cycle
      final card = await fam.addCreditCard(
        name: 'BRAC Bank Visa',
        creditLimit: 100000,
        openingOutstanding: 5000,
        statementDay: 15,
        dueDay: 30,
      );
      await fam.recordCardTransaction(
        cardId: card.id,
        type: CreditCardTxType.purchase,
        amount: 10000,
        note: 'সুপারশপ বাজার',
        date: DateTime(2026, 12, 10),
      );
      await fam.recordCardTransaction(
        cardId: card.id,
        type: CreditCardTxType.cashAdvance,
        amount: 3000,
        note: 'জরুরি ক্যাশ',
        date: DateTime(2026, 12, 17),
      );
      await fam.recordCardTransaction(
        cardId: card.id,
        type: CreditCardTxType.payment,
        amount: 8000,
        note: 'আংশিক বিল পরিশোধ',
        date: DateTime(2026, 12, 18),
      );

      final updatedCard = fam.creditCards.firstWhere((c) => c.id == card.id);
      // 5000 + 10000 + 3000 - 8000 = 10000
      expect(updatedCard.totalOutstanding, 10000.0);
      expect(updatedCard.availableLimit, 90000.0);

      final summary = fam.calculateBillingSummary(
        updatedCard,
        referenceDate: DateTime(2026, 12, 18),
      );
      // FIFO: 8000 pays 5000 opening + 3000 of 10000 billed -> 7000 billed due, 3000 next unbilled
      expect(summary.currentBilledDue, 7000.0);
      expect(summary.nextCycleUnbilled, 3000.0);
      expect(fam.generateMonthlySummaryText(), contains('ক্রেডিট কার্ড বকেয়া: ৳10000'));

      // 4. Paribarik Khoroch Voice Smart Parser + ATM Split Withdrawal + Card Yearly Reward vs Charge
      final vExp = FamilyVoiceParser.parse(
        rawText: 'আজকে ২ কেজি রুই মাছ ৬০০ টাকা বিকাশ থেকে কিনলাম',
        forWhomOptions: fam.forWhomOptions,
        paymentSourceOptions: fam.paymentSourceOptions,
      );
      expect(vExp.isIncome, isFalse);
      expect(vExp.amount, 600.0);
      expect(vExp.quantity, 2.0);
      expect(vExp.unit, 'কেজি');
      expect(vExp.category, 'মাছ ও মাংস');
      expect(vExp.paidBy, 'বিকাশ (bKash)');

      final vInc = FamilyVoiceParser.parse(
        rawText: 'মাসিক বেতন ৪৫০০০ টাকা ব্যাংকে পেলাম',
        forWhomOptions: fam.forWhomOptions,
        paymentSourceOptions: fam.paymentSourceOptions,
      );
      expect(vInc.isIncome, isTrue);
      expect(vInc.amount, 45000.0);
      expect(vInc.paidBy, 'ব্যাংক অ্যাকাউন্ট (Bank)');

      await fam.recordAtmWithdrawal(
        fromBank: 'ব্যাংক অ্যাকাউন্ট (Bank)',
        toPocketAmount: 12000,
        toFamilyCashAmount: 8000,
        note: 'বুথ থেকে তোলা',
      );
      // Earlier default-wallet net (40000 - 12000 - 8000 = 20000) + 12000 ATM split = 32000
      expect(fam.walletBalance('আমার পকেট (My Pocket)'), 32000.0);
      expect(fam.walletBalance('পরিবারের নগদ (Family Cash)'), 8000.0);

      await fam.recordCardTransaction(
        cardId: card.id,
        type: CreditCardTxType.reward,
        amount: 1500,
        note: 'রিওয়ার্ড ক্যাশব্যাক',
      );
      await fam.recordCardTransaction(
        cardId: card.id,
        type: CreditCardTxType.charge,
        amount: 500,
        note: 'এসএমএস চার্জ',
      );
      final ben = fam.cardBenefitSummary(card.id);
      expect(ben.rewards, 1500.0);
      expect(ben.charges, 500.0);
      expect(ben.net, 1000.0);

      // 5. Exact user voice scenario: Transport route + Credit Card even with empty card list!
      final vTransport = FamilyVoiceParser.parse(
        rawText: 'আজকে রাজশাহী কোর্ট স্টেশন থেকে রহনপুর গেলাম ট্রেনে ভাড়া লেগেছে ৬৫ টাকা ক্রেডিট কার্ড থেকে',
        forWhomOptions: fam.forWhomOptions,
        paymentSourceOptions: FamilyFinanceRepository.defaultWallets, // NO cards added yet!
      );
      expect(vTransport.intent, FamilyVoiceIntent.transport);
      expect(vTransport.fromLocation, 'রাজশাহী কোর্ট স্টেশন');
      expect(vTransport.toLocation, 'রহনপুর');
      expect(vTransport.transportMode, FamilyTransportMode.train);
      expect(vTransport.amount, 65.0);
      expect(vTransport.isCreditCardPayment, isTrue);
      expect(vTransport.paidBy, FamilyVoiceParser.genericCreditCardLabel);

      // 6. Transfer, Loan & Card Benefit voice intents
      final vAtm = FamilyVoiceParser.parse(
        rawText: 'ব্যাংক থেকে ২০ হাজার টাকা এটিএম থেকে তুললাম',
        forWhomOptions: fam.forWhomOptions,
        paymentSourceOptions: fam.paymentSourceOptions,
      );
      expect(vAtm.intent, FamilyVoiceIntent.transfer);
      expect(vAtm.amount, 20000.0);

      final vLoan = FamilyVoiceParser.parse(
        rawText: 'কামালকে ৩০০০ টাকা ধার দিলাম',
        forWhomOptions: fam.forWhomOptions,
        paymentSourceOptions: fam.paymentSourceOptions,
      );
      expect(vLoan.intent, FamilyVoiceIntent.loan);
      expect(vLoan.loanPersonName, 'কামাল');
      expect(vLoan.isLoanPayable, isFalse);
      expect(vLoan.amount, 3000.0);

      final vReward = FamilyVoiceParser.parse(
        rawText: 'ব্র্যাক কার্ডে ১৫০০ টাকা রিওয়ার্ড পয়েন্ট পেলাম',
        forWhomOptions: fam.forWhomOptions,
        paymentSourceOptions: fam.paymentSourceOptions,
      );
      expect(vReward.intent, FamilyVoiceIntent.cardBenefit);
      expect(vReward.isCardReward, isTrue);
      expect(vReward.amount, 1500.0);
    });
  });
}
