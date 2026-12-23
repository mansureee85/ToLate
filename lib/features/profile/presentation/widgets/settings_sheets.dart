import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/app_colors.dart';
import '../../../../app/app_text_styles.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/residence_reminder_service.dart';
import '../../../../core/services/settings_preferences_service.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/tenant_residence_repository.dart';

/// 1. Language Selector Sheet
Future<void> showLanguageSelectorSheet(BuildContext context) {
  final prefs = context.read<SettingsPreferencesService>();
  return showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                const Icon(Icons.language_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  ctx.tr('অ্যাপের ভাষা নির্বাচন করুন', 'Select App Language'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
          ),
          RadioListTile<String>(
            value: 'bn',
            groupValue: prefs.languageCode,
            activeColor: AppColors.primary,
            title: const Text('বাংলা (Bangla)'),
            subtitle: Text(ctx.tr('বাংলাদেশের জন্য ডিফল্ট ভাষা', 'Default language for Bangladesh')),
            onChanged: (val) async {
              await prefs.setLanguage(val ?? 'bn');
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ভাষা বাংলা হিসেবে সংরক্ষিত হয়েছে।')),
                );
              }
            },
          ),
          RadioListTile<String>(
            value: 'en',
            groupValue: prefs.languageCode,
            activeColor: AppColors.primary,
            title: const Text('English'),
            subtitle: const Text('International English locale'),
            onChanged: (val) async {
              await prefs.setLanguage(val ?? 'en');
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Language preference saved as English.')),
                );
              }
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
}

/// 2. Notification Preferences Sheet
Future<void> showNotificationPreferencesSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Consumer<SettingsPreferencesService>(
      builder: (ctx, prefs, _) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.notifications_active_outlined, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    ctx.tr('নোটিফিকেশন পছন্দ', 'Notification Preferences'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: Text(ctx.tr('বর্তমান বাসার ঠিকানা রিমাইন্ডার', 'Current Residence Reminder')),
                subtitle: Text(ctx.tr(
                  'বাসার ঠিকানা যোগ না করা পর্যন্ত প্রতিদিন ৩ বার রিমাইন্ডার নোটিফিকেশন',
                  'Daily reminders (3x/day) until you add your current residence address',
                )),
                value: prefs.notifyResidenceReminder,
                onChanged: (v) async {
                  await prefs.updateNotifications(residenceReminder: v);
                  if (ctx.mounted) {
                    final uid = ctx.read<AuthRepository>().currentUser?.id;
                    final hasRes = uid != null &&
                        ctx.read<TenantResidenceRepository>().getResidenceForTenant(uid) != null;
                    await ResidenceReminderService.syncResidenceReminders(
                      isLoggedIn: uid != null,
                      hasResidence: hasRes,
                      isEnabled: v,
                    );
                  }
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: Text(ctx.tr('ভাড়াটিয়া যাচাই ও ইনবক্স মেসেজ', 'Tenancy Verification & Inbox Messages')),
                subtitle: Text(ctx.tr('নতুন ভাড়াটিয়া অনুরোধ ও চ্যাট বার্তার নোটিফিকেশন', 'Alerts for tenancy requests and new chat messages')),
                value: prefs.notifyTenancyAndMessages,
                onChanged: (v) => prefs.updateNotifications(tenancyAndMessages: v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: Text(ctx.tr('সার্চ অ্যালার্ট (নতুন বাসা)', 'Search Alerts (New Homes)')),
                subtitle: Text(ctx.tr('সংরক্ষিত এলাকা ও বাজেটে নতুন বিজ্ঞাপন এলে অ্যালার্ট', 'Notify when new homes match your saved area & budget')),
                value: prefs.notifySearchAlerts,
                onChanged: (v) => prefs.updateNotifications(searchAlerts: v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: Text(ctx.tr('বিজ্ঞাপন ও মাসিক ভাড়া আপডেট', 'Listing & Monthly Rent Updates')),
                subtitle: Text(ctx.tr('বিজ্ঞাপন অনুমোদন, পরিদর্শন ও ভাড়া রসিদ রিমাইন্ডার', 'Approval status, visit updates, and rent receipt reminders')),
                value: prefs.notifyListingUpdates,
                onChanged: (v) => prefs.updateNotifications(listingUpdates: v),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 3. Privacy & Data Security Controls Sheet
Future<void> showPrivacyControlsSheet(BuildContext context) {
  final authRepo = context.read<AuthRepository>();
  final current = authRepo.currentUser?.privacySettings ?? const UserPrivacySettings();

  bool showPhone = current.showPhoneNumber;
  bool allowMessages = current.allowInAppMessages;
  bool allowCalls = current.allowPhoneCalls;
  bool allowWhatsApp = current.allowWhatsApp;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.security_rounded, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    ctx.tr('গোপনীয়তা ও ডেটা সুরক্ষা', 'Privacy & Data Security'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ctx.tr(
                    'আপনার NID ছবি কখনোই আমাদের সার্ভারে সংরক্ষণ করা হয় না। ভেরিফিকেশন শেষে শুধু যাচাইকৃত স্ট্যাটাস রাখা হয়।',
                    'Your NID photo is never saved on our servers. Only the verified badge status is stored.',
                  ),
                  style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: Text(ctx.tr('প্রোফাইলে ফোন নম্বর দেখান', 'Show Phone Number on Profile')),
                value: showPhone,
                onChanged: (v) => setSheetState(() => showPhone = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: Text(ctx.tr('অ্যাপের ভেতর মেসেজ গ্রহণ করুন', 'Allow In-App Messages')),
                value: allowMessages,
                onChanged: (v) => setSheetState(() => allowMessages = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: Text(ctx.tr('সরাসরি ফোন কল অনুমতি দিন', 'Allow Direct Phone Calls')),
                value: allowCalls,
                onChanged: (v) => setSheetState(() => allowCalls = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                title: Text(ctx.tr('WhatsApp যোগাযোগের অনুমতি দিন', 'Allow WhatsApp Contact')),
                value: allowWhatsApp,
                onChanged: (v) => setSheetState(() => allowWhatsApp = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (authRepo.currentUser != null) {
                      await authRepo.updateProfile(
                        privacySettings: UserPrivacySettings(
                          showPhoneNumber: showPhone,
                          allowInAppMessages: allowMessages,
                          allowPhoneCalls: allowCalls,
                          allowWhatsApp: allowWhatsApp,
                        ),
                      );
                    }
                    if (ctx.mounted) {
                      final msg = ctx.trRead(
                        'গোপনীয়তা সেটিংস সংরক্ষিত হয়েছে!',
                        'Privacy settings saved!',
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(msg),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  },
                  child: Text(ctx.tr('পরিবর্তন সংরক্ষণ করুন', 'Save Changes')),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 4. Help & Support Sheet (FAQs + Direct Support Channels)
Future<void> showHelpSupportSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (ctx, scrollCtrl) => ListView(
        controller: scrollCtrl,
        padding: const EdgeInsets.all(18),
        children: [
          Row(
            children: [
              const Icon(Icons.support_agent_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                ctx.tr('সাহায্য ও সাপোর্ট', 'Help & Support'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            ctx.tr('সাধারণ প্রশ্নোত্তর (FAQ)', 'Frequently Asked Questions (FAQ)'),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 6),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              ctx.tr('কীভাবে বাসা বা জমির বিজ্ঞাপন দেব?', 'How do I post a rental or land listing?'),
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  ctx.tr(
                    'নিচের "পোস্ট" ট্যাবে গিয়ে ক্যাটাগরি, বিভাগ-জেলা-এলাকা, ভাড়া/দাম ও বিবরণ দিয়ে প্রকাশ করুন। ছবি বা ভিডিও না দিলেও ফেসবুক পোস্টের মতো প্রকাশিত হবে।',
                    'Go to the "Post" tab below, choose category, location, rent/price, and details. Even without photos or video, it publishes cleanly like a Facebook post.',
                  ),
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              ctx.tr('ভাড়াটিয়া রিভিউ কে দিতে পারবে?', 'Who can write a tenant review?'),
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  ctx.tr(
                    'শুধুমাত্র ওই বাসার প্রকৃত ভাড়াটিয়া (মালিক যার "ভাড়াটিয়া যাচাই অনুরোধ" গ্রহণ করেছেন) বর্তমান বা প্রাক্তন ভাড়াটিয়া হিসেবে রিভিউ দিতে পারবেন।',
                    'Only verified current or former tenants whose tenancy request was accepted by the owner can post reviews.',
                  ),
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              ctx.tr('NID ভেরিফিকেশন কতটা নিরাপদ?', 'How safe is NID Verification?'),
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  ctx.tr(
                    'আপনার NID ছবি তাৎক্ষণিকভাবে AI দিয়ে যাচাই করা হয় এবং কোথাও সংরক্ষণ করা হয় না। শুধু "NID যাচাইকৃত" ব্যাজ প্রোফাইলে যুক্ত হয়।',
                    'Your NID image is verified instantly by AI and is never stored anywhere. Only the "NID Verified" badge is added to your profile.',
                  ),
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Text(
            ctx.tr('সরাসরি যোগাযোগ করুন', 'Contact Us Directly'),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const CircleAvatar(
              backgroundColor: AppColors.primaryLight,
              child: Icon(Icons.email_outlined, color: AppColors.primary),
            ),
            title: Text(ctx.tr('সাপোর্ট ইমেইল', 'Support Email')),
            subtitle: const Text('support@tolate.bd'),
            onTap: () => launchUrl(
              Uri(scheme: 'mailto', path: 'support@tolate.bd', query: 'subject=ToLate%20App%20Support'),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: Colors.green.shade50,
              child: const Icon(Icons.chat_rounded, color: Color(0xFF25D366)),
            ),
            title: Text(ctx.tr('WhatsApp হেল্পলাইন', 'WhatsApp Helpline')),
            subtitle: Text(ctx.tr('তাৎক্ষণিক সাহায্যের জন্য মেসেজ দিন', 'Message us for instant help')),
            onTap: () => launchUrl(
              Uri.https('wa.me', '/', {'text': 'Assalamu Alaikum, I need help with ToLate App.'}),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ],
      ),
    ),
  );
}

/// 5. Terms of Service & Privacy Policy Sheet
Future<void> showTermsAndPrivacySheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (ctx, scrollCtrl) => ListView(
        controller: scrollCtrl,
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              const Icon(Icons.description_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ctx.tr('সেবা শর্তাবলী ও গোপনীয়তা নীতিমালা', 'Terms of Service & Privacy Policy'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _policySection(
            ctx.tr('১. প্ল্যাটফর্মের ভূমিকা ও বাড়ি ভাড়া নিয়ন্ত্রণ আইন, ১৯৯১', '1. Platform Role & Premises Rent Control Act, 1991'),
            ctx.tr(
              'ToLate Bangladesh একটি উন্মুক্ত ডিজিটাল বিজ্ঞাপন ও যোগাযোগ প্ল্যাটফর্ম। এটি সরাসরি কোনো বাড়িওয়ালা, ভাড়াটিয়া, ক্রেতা বা বিক্রেতার প্রতিনিধি বা চুক্তির পক্ষ নয়। বাংলাদেশের "বাড়ি ভাড়া নিয়ন্ত্রণ আইন, ১৯৯১" (Premises Rent Control Act, 1991) অনুযায়ী লিখিত ভাড়া চুক্তি, অগ্রিম, ভাড়া রসিদ ও নোটিশ সংক্রান্ত সকল আইনি দায়বদ্ধতা সরাসরি বাড়িওয়ালা ও ভাড়াটিয়ার।',
              'ToLate Bangladesh is an open digital listing and communication platform and is not a party to any rental or sale contract. Under the Premises Rent Control Act, 1991 (Bangladesh), all rental agreements, advance deposits, rent receipts, and notice periods are solely the legal responsibility of the landlord and tenant.',
            ),
          ),
          _policySection(
            ctx.tr('২. জমি-ফ্ল্যাট কেনাবেচা (সম্পত্তি হস্তান্তর আইন, ১৮৮২ ও রেজিস্ট্রেশন আইন, ১৯০৮)', '2. Property Sale (Transfer of Property Act, 1882 & Registration Act, 1908)'),
            ctx.tr(
              'জমি, প্লট বা ফ্ল্যাট কেনাবেচার ক্ষেত্রে "সম্পত্তি হস্তান্তর আইন, ১৮৮২" এবং "রেজিস্ট্রেশন আইন, ১৯০৮" অনুযায়ী মূল দলিল, খতিয়ান, নামজারি (Mutation), পর্চা ও মালিকানা সরাসরি সরেজমিনে যাচাই করা ক্রেতা ও বিক্রেতার নিজস্ব দায়িত্ব।',
              'For land or flat purchases, verifying original title deeds, Khatian, Mutation, and legal ownership under the Transfer of Property Act, 1882 and the Registration Act, 1908 is strictly the responsibility of the buyer and seller.',
            ),
          ),
          _policySection(
            ctx.tr('৩. প্রতারণা প্রতিরোধ (সাইবার সুরক্ষা ও তথ্য-প্রযুক্তি আইন, ২০০৬ এবং ভোক্তা অধিকার আইন, ২০০৯)', '3. Anti-Fraud (Cyber Security & ICT Act, 2006 & Consumers\' Right Protection Act, 2009)'),
            ctx.tr(
              'ভুয়া বিজ্ঞাপন, মিথ্যা ছবি, পরিচয় জালিয়াতি, অগ্রিম টাকা নিয়ে প্রতারণা বা উদ্দেশ্যমূলক মানহানিকর রিভিউ পোস্ট করা বাংলাদেশের প্রচলিত সাইবার সুরক্ষা আইন, তথ্য ও যোগাযোগ প্রযুক্তি আইন, ২০০৬ এবং ভোক্তা অধিকার সংরক্ষণ আইন, ২০০৯ অনুযায়ী দণ্ডনীয় অপরাধ। অভিযোগ প্রমাণিত হলে অ্যাকাউন্ট স্থায়ীভাবে স্থগিত করা হবে এবং আইন প্রয়োগকারী সংস্থাকে প্রয়োজনীয় সহায়তা করা হতে পারে।',
              'Posting fake listings, misleading photos, identity fraud, advance-payment scams, or defamatory reviews is prohibited and punishable under Bangladesh Cyber Security laws, the ICT Act, 2006, and the Consumers\' Right Protection Act, 2009. Violating accounts will be permanently suspended.',
            ),
          ),
          _policySection(
            ctx.tr('৪. যাচাইকৃত ভাড়াটিয়া রিভিউ নীতিমালা', '4. Verified Tenant Review Policy'),
            ctx.tr(
              'শুধুমাত্র মালিক-অনুমোদিত বর্তমান ও প্রাক্তন ভাড়াটিয়ারাই রিভিউ লিখতে পারবেন। সকল রিভিউ অবশ্যই সত্য, শালীন ও তথ্যভিত্তিক হতে হবে। ব্যক্তিগত আক্রমণ, অশালীন ভাষা বা ভুয়া অভিযোগ কঠোরভাবে নিষিদ্ধ।',
              'Only landlord-verified current and former tenants may post reviews. All reviews must be factual and respectful; personal attacks, abusive language, or false allegations are strictly prohibited.',
            ),
          ),
          _policySection(
            ctx.tr('৫. সংগৃহীত ডেটা, পারমিশন ও তৃতীয়-পক্ষ সার্ভিস (Google Play Data Safety)', '5. Data Collected, Permissions & Third-Party Services (Google Play Data Safety)'),
            ctx.tr(
              'অ্যাপটি পরিচালনার জন্য আপনার নাম, মোবাইল নম্বর, ইমেইল, প্রোফাইল/বিজ্ঞাপনের ছবি, লোকেশন/ম্যাপ লিংক এবং চ্যাট বার্তা ব্যবহার করা হয়। ভয়েস সার্চের জন্য মাইক্রোফোন এবং ছবি আপলোডের জন্য ক্যামেরা/গ্যালারি পারমিশন কেবল আপনার অনুমতিতেই ব্যবহৃত হয়।\n\nতৃতীয়-পক্ষ সার্ভিস: অথেন্টিকেশন ও ডেটা স্টোরেজের জন্য Google Firebase (Auth, Firestore, Storage), Google Sign-In, ম্যাপের জন্য Google Maps এবং ভয়েস সার্চ ও তাৎক্ষণিক NID যাচাইয়ের জন্য Google Gemini AI ব্যবহৃত হয়।',
              'We collect your name, phone number, email, profile/listing photos, location/map links, and in-app chat messages to operate the service. Microphone (voice search) and Camera/Gallery permissions are accessed only with your consent.\n\nThird-party services: Google Firebase (Auth, Firestore, Storage), Google Sign-In, Google Maps, and Google Gemini AI (for voice search & instant NID verification).',
            ),
          ),
          _policySection(
            ctx.tr('৬. NID গোপনীয়তা সুরক্ষা (জাতীয় পরিচয় নিবন্ধন আইন)', '6. NID Privacy Protection (National Identity Registration Act)'),
            ctx.tr(
              'বাংলাদেশের জাতীয় পরিচয় নিবন্ধন আইন ও ডেটা সুরক্ষা নীতির প্রতি শ্রদ্ধাশীল থেকে, NID ভেরিফিকেশন সম্পূর্ণ ঐচ্ছিক এবং কেবল আপনার স্পষ্ট সম্মতিতেই করা হয়। আপনার NID কার্ডের ছবি বা পূর্ণ নম্বর আমাদের সার্ভারে কখনোই সংরক্ষণ করা হয় না—তাৎক্ষণিক AI যাচাই শেষে শুধু "NID যাচাইকৃত" ব্যাজ ও শেষ ৪ ডিজিট রাখা হয়।',
              'In compliance with Bangladesh National Identity Registration principles, NID verification is optional and performed only with your explicit consent. Your NID image and full number are never stored on our servers—only the verified badge status and last 4 digits are retained.',
            ),
          ),
          _policySection(
            ctx.tr('৭. শিশুদের গোপনীয়তা ও বয়সসীমা (Children\'s Privacy)', '7. Children\'s Privacy & Age Requirement'),
            ctx.tr(
              'ToLate অ্যাপটি ১৮ বছর বা তদূর্ধ্ব প্রাপ্তবয়স্ক ব্যবহারকারীদের জন্য তৈরি। আমরা জেনেশুনে ১৩ বছরের নিচে কোনো শিশুর ব্যক্তিগত তথ্য সংগ্রহ করি না।',
              'ToLate is intended for users aged 18 and above. We do not knowingly collect personal data from children under 13.',
            ),
          ),
          _policySection(
            ctx.tr('৮. অ্যাকাউন্ট ও ডেটা অপসারণ (Account & Data Deletion)', '8. Account & Data Deletion'),
            ctx.tr(
              'আপনি যেকোনো সময় অ্যাপের "সেটিংস ও নিরাপত্তা → অ্যাকাউন্ট মুছে ফেলুন" অথবা support@tolate.bd ইমেইলে অনুরোধ পাঠিয়ে আপনার অ্যাকাউন্ট ও সকল ব্যক্তিগত ডেটা স্থায়ীভাবে মুছে ফেলতে পারবেন। ৩ কর্মদিবসের মধ্যে আপনার সকল তথ্য অপসারণ করা হবে।',
              'You can permanently delete your account and all personal data anytime via "Settings & Privacy → Delete Account" or by emailing support@tolate.bd. All personal data is erased within 3 business days.',
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _policySection(String title, String body) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.headingSmall.copyWith(fontSize: 14)),
        const SizedBox(height: 4),
        Text(body, style: AppTextStyles.bodyMedium.copyWith(height: 1.5)),
      ],
    ),
  );
}
