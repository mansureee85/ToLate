import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/services/contact_picker_helper.dart';
import '../../../core/services/contact_share_helper.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/models/shifting_service_ad_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/shifting_service_repository.dart';
import '../../reviews/presentation/widgets/star_rating_selector.dart';

/// Directory of collected Pickup Van, House Shifting, WiFi & AC Shifting Service Ads.
/// Admins can add real collected service provider ads directly here.
class ShiftingServicesScreen extends StatefulWidget {
  const ShiftingServicesScreen({super.key});

  @override
  State<ShiftingServicesScreen> createState() => _ShiftingServicesScreenState();
}

class _ShiftingServicesScreenState extends State<ShiftingServicesScreen> {
  String _selectedType = 'সবগুলো';
  final List<String> _serviceTypes = const [
    'সবগুলো',
    'পিকআপ ভ্যান',
    'বাসা বদল প্যাকেজ',
    'WiFi সংযোগ',
    'এসি শিফটিং',
  ];

  void _openAddServiceAdDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final cityCtrl = TextEditingController(text: 'রাজশাহী');
    final phoneCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String serviceType = 'পিকআপ ভ্যান';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('নতুন বাসা বদল সার্ভিস অ্যাড যুক্ত করুন'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppLabeledField(
                  label: 'সার্ভিসের ধরন',
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: serviceType,
                    decoration: AppLabeledField.decoration(),
                    items: const ['পিকআপ ভ্যান', 'বাসা বদল প্যাকেজ', 'WiFi সংযোগ', 'এসি শিফটিং']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setDialogState(() => serviceType = v ?? 'পিকআপ ভ্যান'),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: 'প্রতিষ্ঠান বা ড্রাইভারের নাম',
                  child: TextField(
                    controller: nameCtrl,
                    decoration: AppLabeledField.decoration(hint: 'যেমন: রাজশাহী পিকআপ সার্ভিস'),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: 'শহর / এলাকা',
                  child: TextField(
                    controller: cityCtrl,
                    decoration: AppLabeledField.decoration(hint: 'যেমন: রাজশাহী'),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: 'ফোন / WhatsApp নম্বর',
                  child: TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: AppLabeledField.decoration(
                      hint: '017XXXXXXXX',
                      suffixIcon: ContactPickerHelper.buildPickerButton(
                        context: ctx,
                        phoneController: phoneCtrl,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: 'আনুমানিক ভাড়া (ঐচ্ছিক)',
                  child: TextField(
                    controller: priceCtrl,
                    decoration: AppLabeledField.decoration(
                      hint: 'যেমন: শহরের ভেতর ১,৫০০৳ থেকে শুরু',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: 'বিস্তারিত বিবরণ',
                  child: TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: AppLabeledField.decoration(hint: 'সার্ভিস সম্পর্কে সংক্ষেপে লিখুন'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('বাতিল'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) {
                  return;
                }
                await context.read<ShiftingServiceRepository>().addServiceAd(
                      providerName: nameCtrl.text,
                      serviceType: serviceType,
                      city: cityCtrl.text,
                      phoneNumber: phoneCtrl.text,
                      priceHint: priceCtrl.text,
                      description: descCtrl.text.trim().isEmpty
                          ? 'নিরাপদ ও দ্রুত $serviceType সার্ভিস।'
                          : descCtrl.text,
                    );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('সার্ভিস বিজ্ঞাপন সফলভাবে প্রকাশিত হয়েছে!'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              },
              child: const Text('প্রকাশ করুন'),
            ),
          ],
        ),
      ),
    );
  }

  void _openRateCrewDialog(BuildContext context, ShiftingServiceAdModel ad) {
    double behavior = 5.0;
    double careful = 5.0;
    double punctuality = 5.0;
    double pricing = 5.0;
    final commentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            ctx.tr('${ad.providerName} — টিম রেটিং দিন', 'Rate ${ad.providerName}'),
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StarRatingSelector(
                  label: ctx.tr('১. টিমের আচরণ (Behavior)', '1. Team Behavior'),
                  rating: behavior,
                  onRatingChanged: (v) => setDialogState(() => behavior = v),
                ),
                const SizedBox(height: 8),
                StarRatingSelector(
                  label: ctx.tr('২. মালামাল ওঠানামার যত্ন (Careful Handling)', '2. Careful Goods Handling'),
                  rating: careful,
                  onRatingChanged: (v) => setDialogState(() => careful = v),
                ),
                const SizedBox(height: 8),
                StarRatingSelector(
                  label: ctx.tr('৩. সময়ানুবর্তিতা (Punctuality)', '3. Punctuality'),
                  rating: punctuality,
                  onRatingChanged: (v) => setDialogState(() => punctuality = v),
                ),
                const SizedBox(height: 8),
                StarRatingSelector(
                  label: ctx.tr('৪. ভাড়ার স্বচ্ছতা (Fair Pricing)', '4. Fair Pricing'),
                  rating: pricing,
                  onRatingChanged: (v) => setDialogState(() => pricing = v),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: ctx.tr('আপনার অভিজ্ঞতা লিখুন', 'Write Your Experience'),
                  child: TextField(
                    controller: commentCtrl,
                    maxLines: 3,
                    decoration: AppLabeledField.decoration(
                      hint: ctx.tr('যেমন: খুব যত্ন করে ফ্রিজ ও আলমারি নামিয়েছে', 'e.g. Handled furniture very carefully'),
                    ).copyWith(
                      suffixIcon: ctx.read<AiConfigService>().isVoiceEnabled
                          ? IconButton(
                              icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 19),
                              onPressed: () async {
                                final spoken = await VoiceInputSheet.dictateText(
                                  ctx,
                                  title: ctx.trRead('ভ্যান টিম সম্পর্কে অভিজ্ঞতা বলুন', 'Speak Crew Review'),
                                  exampleHint: ctx.trRead('আচরণ ও মালামাল ওঠানামার যত্ন সম্পর্কে বলুন', 'Share behavior & goods handling'),
                                  fieldHint: 'Shifting van and labor crew review',
                                  samplePhrases: const [
                                    'টিমের ব্যবহার খুব ভালো, ফ্রিজ ও আলমারি যত্ন করে নামিয়েছে',
                                    'সময়মতো এসেছে এবং বাড়তি কোনো ভাড়া চায়নি',
                                  ],
                                );
                                if (spoken != null && spoken.isNotEmpty) {
                                  commentCtrl.text = commentCtrl.text.trim().isEmpty
                                      ? spoken
                                      : '${commentCtrl.text.trim()} $spoken';
                                }
                              },
                            )
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('বাতিল', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                final user = context.read<AuthRepository>().currentUser;
                await context.read<ShiftingServiceRepository>().addCrewRating(
                      serviceAdId: ad.id,
                      authorUserId: user?.id ?? 'guest',
                      authorName: user?.displayName ?? ctx.trRead('ব্যবহারকারী', 'User'),
                      behaviorRating: behavior,
                      carefulHandlingRating: careful,
                      punctualityRating: punctuality,
                      fairPricingRating: pricing,
                      comment: commentCtrl.text,
                    );
                if (ctx.mounted) {
                  final msg = ctx.trRead('ভ্যান টিমের রেটিং যুক্ত হয়েছে!', 'Crew rating submitted!');
                  Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(msg),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                }
              },
              child: Text(ctx.tr('রেটিং জমা দিন', 'Submit Rating')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ShiftingServiceRepository>();
    final user = context.watch<AuthRepository>().currentUser;
    final filtered = _selectedType == 'সবগুলো'
        ? repo.ads
        : repo.ads.where((a) => a.serviceType == _selectedType).toList();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('বাসা বদল ও পিকআপ সার্ভিস', 'House Shifting & Pickup Van'))),
      floatingActionButton: (user != null && user.isAdmin)
          ? FloatingActionButton.extended(
              onPressed: () => _openAddServiceAdDialog(context),
              icon: const Icon(Icons.add_business_rounded),
              label: Text(context.tr('অ্যাড যুক্ত করুন', 'Add Service Ad')),
            )
          : null,
      body: Column(
        children: [
          // Top Announcement Banner
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_shipping_outlined, color: AppColors.primary, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.tr(
                      'এখন থেকে ToLate অ্যাপের মাধ্যমেই আপনার শহরের বিশ্বস্ত পিকআপ ভ্যান, বাসা বদলের লেবার, WiFi ও এসি শিফটিং সার্ভিস খুঁজে পাবেন।',
                      'Find trusted pickup vans, house shifting labor, WiFi setup, and AC shifting services in your city right inside ToLate.',
                    ),
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),

          // Filter Chips
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _serviceTypes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final type = _serviceTypes[index];
                final isSelected = _selectedType == type;
                final labelMap = {
                  'সবগুলো': context.tr('সবগুলো', 'All'),
                  'পিকআপ ভ্যান': context.tr('পিকআপ ভ্যান', 'Pickup Van'),
                  'বাসা বদল প্যাকেজ': context.tr('বাসা বদল প্যাকেজ', 'Shifting Package'),
                  'WiFi সংযোগ': context.tr('WiFi সংযোগ', 'WiFi Setup'),
                  'এসি শিফটিং': context.tr('এসি শিফটিং', 'AC Shifting'),
                };
                return ChoiceChip(
                  selected: isSelected,
                  selectedColor: AppColors.primaryLight,
                  label: Text(
                    labelMap[type] ?? type,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                  onSelected: (_) => setState(() => _selectedType = type),
                );
              },
            ),
          ),

          Expanded(
            child: filtered.isEmpty
                ? AppEmptyState(
                    icon: Icons.local_shipping_outlined,
                    title: context.tr(
                      'এই ক্যাটাগরিতে এখনো কোনো সার্ভিস অ্যাড নেই',
                      'No Service Ads in This Category Yet',
                    ),
                    message: context.tr(
                      'খুব দ্রুতই আমাদের সংগৃহীত বিশ্বস্ত পিকআপ ভ্যান ও বাসা বদল সার্ভিসের বিজ্ঞাপন এখানে যুক্ত করা হবে।',
                      'Verified pickup van and house shifting providers collected by our team will appear here soon.',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final ad = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.shade50,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: Colors.amber.shade300),
                                      ),
                                      child: Text(
                                        'স্পন্সরড • ${ad.serviceType}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.amber.shade900,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    ad.city,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                ad.providerName,
                                style: AppTextStyles.headingSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(ad.description, style: AppTextStyles.bodyMedium),
                              if (ad.priceHint != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  ad.priceHint!,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              // Multi-criteria Crew Rating Summary
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: ad.ratings.isEmpty
                                    ? Text(
                                        context.tr(
                                          'এখনো কোনো রেটিং নেই — প্রথম রেটিং দিন!',
                                          'No ratings yet — be the first to rate this crew!',
                                        ),
                                        style: AppTextStyles.bodySmall,
                                      )
                                    : Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${ad.overallRating.toStringAsFixed(1)} / 5.0',
                                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                context.tr('(${ad.ratings.length} রিভিউ)', '(${ad.ratings.length} reviews)'),
                                                style: AppTextStyles.bodySmall,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 4,
                                            children: [
                                              Text(
                                                context.tr(
                                                  'আচরণ: ${ad.avgBehavior.toStringAsFixed(1)}★',
                                                  'Behavior: ${ad.avgBehavior.toStringAsFixed(1)}★',
                                                ),
                                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                              ),
                                              Text(
                                                context.tr(
                                                  'মালামাল যত্ন: ${ad.avgCarefulHandling.toStringAsFixed(1)}★',
                                                  'Care: ${ad.avgCarefulHandling.toStringAsFixed(1)}★',
                                                ),
                                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                              ),
                                              Text(
                                                context.tr(
                                                  'সময়ানুবর্তিতা: ${ad.avgPunctuality.toStringAsFixed(1)}★',
                                                  'Time: ${ad.avgPunctuality.toStringAsFixed(1)}★',
                                                ),
                                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                              ),
                                              Text(
                                                context.tr(
                                                  'ভাড়া: ${ad.avgFairPricing.toStringAsFixed(1)}★',
                                                  'Price: ${ad.avgFairPricing.toStringAsFixed(1)}★',
                                                ),
                                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.star_outline_rounded, size: 17),
                                      label: Text(context.tr('রেটিং দিন', 'Rate Crew')),
                                      onPressed: () => _openRateCrewDialog(context, ad),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      icon: const Icon(Icons.call_rounded, size: 17),
                                      label: Text(context.tr('কল করুন', 'Call')),
                                      onPressed: () =>
                                          ContactShareHelper.callPhone(ad.phoneNumber),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF25D366),
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.chat_rounded, size: 17),
                                  label: const Text('WhatsApp'),
                                  onPressed: () => ContactShareHelper.openWhatsApp(
                                    rawPhone: ad.phoneNumber,
                                    message:
                                        'আসসালামু আলাইকুম, ToLate অ্যাপে আপনার "${ad.serviceType}" বিজ্ঞাপন দেখে যোগাযোগ করছি।',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
