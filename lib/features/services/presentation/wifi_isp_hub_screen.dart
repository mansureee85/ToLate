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
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/community_hub_repository.dart';
import '../../feed/presentation/widgets/post_comments_sheet.dart';
import '../../reviews/presentation/widgets/star_rating_selector.dart';

/// Area-wise WiFi / ISP Provider Account & Service Rating Hub.
/// ISPs can open their own provider profile, and users rate Speed, Quick Support & Value.
class WifiIspHubScreen extends StatefulWidget {
  const WifiIspHubScreen({super.key});

  @override
  State<WifiIspHubScreen> createState() => _WifiIspHubScreenState();
}

class _WifiIspHubScreenState extends State<WifiIspHubScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openRegisterIspDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final districtCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final pkgCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('WiFi / ISP প্রোভাইডার অ্যাকাউন্ট খুলুন', 'Register WiFi / ISP Account')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLabeledField(
                label: ctx.tr('WiFi / ISP কোম্পানির নাম', 'WiFi / ISP Company Name'),
                child: TextField(
                  controller: nameCtrl,
                  decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: পদ্মা নেট / লিংক৩', 'e.g. Padma Net / Link3')),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('জেলা / শহর', 'District / City'),
                child: TextField(
                  controller: districtCtrl,
                  decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: রাজশাহী / ঢাকা', 'e.g. Rajshahi / Dhaka')),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('সার্ভিস কভারেজ এলাকা', 'Coverage Area'),
                child: TextField(
                  controller: areaCtrl,
                  decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: সাহেব বাজার, উপশহর', 'e.g. Shaheb Bazar, Uposhohor')),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('প্যাকেজ ও মাসিক বিল', 'Packages & Monthly Price'),
                child: TextField(
                  controller: pkgCtrl,
                  maxLines: 2,
                  decoration: AppLabeledField.decoration(
                    hint: ctx.tr('যেমন: ১০ Mbps — ৫০০৳, ২০ Mbps — ৮০০৳', 'e.g. 10 Mbps - 500 BDT, 20 Mbps - 800 BDT'),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('কল / WhatsApp সাপোর্ট নম্বর', 'Support Call / WhatsApp Number'),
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
              if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) return;
              final user = context.read<AuthRepository>().currentUser;
              await context.read<CommunityHubRepository>().registerWifiProvider(
                    ownerUserId: user?.id ?? 'guest',
                    companyName: nameCtrl.text,
                    district: districtCtrl.text.trim().isEmpty ? 'বাংলাদেশ' : districtCtrl.text,
                    coverageArea: areaCtrl.text,
                    packageSummary: pkgCtrl.text,
                    phoneNumber: phoneCtrl.text,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('অ্যাকাউন্ট খুলুন', 'Register ISP')),
          ),
        ],
      ),
    );
  }

  void _openRateIspDialog(BuildContext context, WifiIspProviderModel isp) {
    double speed = 4.5;
    double support = 4.5;
    double value = 4.5;
    final commentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            ctx.tr('${isp.companyName} — WiFi রেটিং দিন', 'Rate ${isp.companyName}'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StarRatingSelector(
                  label: ctx.tr('১. ইন্টারনেট গতি ও স্থায়িত্ব (Speed)', '1. Speed & Stability'),
                  rating: speed,
                  onRatingChanged: (v) => setDialogState(() => speed = v),
                ),
                const SizedBox(height: 8),
                StarRatingSelector(
                  label: ctx.tr('২. সমস্যা হলে দ্রুত সাপোর্ট (Quick Support)', '2. Quick Problem Support'),
                  rating: support,
                  onRatingChanged: (v) => setDialogState(() => support = v),
                ),
                const SizedBox(height: 8),
                StarRatingSelector(
                  label: ctx.tr('৩. মাসিক বিলের মান (Value for Money)', '3. Value for Money'),
                  rating: value,
                  onRatingChanged: (v) => setDialogState(() => value = v),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: ctx.tr('আপনার অভিজ্ঞতা লিখুন', 'Your Experience'),
                  child: TextField(
                    controller: commentCtrl,
                    maxLines: 2,
                    decoration: AppLabeledField.decoration(
                      hint: ctx.tr('যেমন: রাতে স্পিড ভালো থাকে, কল দিলে ১ ঘণ্টায় ঠিক করে দেয়', 'e.g. Stable speed at night, quick support'),
                    ).copyWith(
                      suffixIcon: ctx.read<AiConfigService>().isVoiceEnabled
                          ? IconButton(
                              icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 19),
                              onPressed: () async {
                                final spoken = await VoiceInputSheet.dictateText(
                                  ctx,
                                  title: ctx.trRead('WiFi সার্ভিস সম্পর্কে বলুন', 'Speak WiFi Review'),
                                  exampleHint: ctx.trRead('গতি ও সাপোর্ট কেমন তা বলুন', 'Describe speed and customer support'),
                                  fieldHint: 'WiFi ISP service review in Bangladesh',
                                  samplePhrases: const [
                                    'রাতে স্পিড ভালো থাকে, লাইন কাটলে দ্রুত ঠিক করে দেয়',
                                    'দাম অনুযায়ী গতি ভালো, তবে বৃষ্টির সময় একটু স্লো হয়',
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
                await context.read<CommunityHubRepository>().addWifiReview(
                      providerId: isp.id,
                      authorUserId: user?.id ?? 'guest',
                      authorName: user?.displayName ?? ctx.trRead('ব্যবহারকারী', 'User'),
                      speedRating: speed,
                      supportRating: support,
                      valueRating: value,
                      comment: commentCtrl.text,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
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
    final repo = context.watch<CommunityHubRepository>();
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? repo.wifiProviders
        : repo.wifiProviders
            .where((w) =>
                w.companyName.toLowerCase().contains(query) ||
                w.coverageArea.toLowerCase().contains(query) ||
                w.district.toLowerCase().contains(query))
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('এলাকার WiFi ও ISP সার্ভিস', 'Local WiFi & ISP Ratings')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openRegisterIspDialog(context),
        icon: const Icon(Icons.wifi_rounded),
        label: Text(context.tr('WiFi অ্যাকাউন্ট খুলুন', 'Register ISP')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: context.tr(
                  'এলাকা বা WiFi কোম্পানির নাম খুঁজুন...',
                  'Search by area or WiFi provider name...',
                ),
                suffixIcon: context.watch<AiConfigService>().isVoiceEnabled
                    ? IconButton(
                        icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                        onPressed: () async {
                          final spoken = await VoiceInputSheet.dictateText(
                            context,
                            title: context.trRead('এলাকা বা WiFi কোম্পানির নাম বলুন', 'Speak Area or WiFi Provider'),
                            exampleHint: context.trRead('এলাকা বা ISP-এর নাম বলুন', 'Say area or ISP name'),
                            fieldHint: 'Search WiFi ISP by area',
                            samplePhrases: const ['উপশহর', 'লক্ষ্মীপুর', 'মিরপুর', 'পদ্মা নেট'],
                          );
                          if (spoken != null && spoken.isNotEmpty && mounted) {
                            setState(() => _searchCtrl.text = spoken.trim());
                          }
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? AppEmptyState(
                    icon: Icons.wifi_find_outlined,
                    title: context.tr('এখনো কোনো WiFi প্রোভাইডার যুক্ত হয়নি', 'No WiFi Providers Yet'),
                    message: context.tr(
                      'WiFi/ISP প্রোভাইডাররা নিজেরাই অ্যাকাউন্ট খুলতে পারবেন এবং ব্যবহারকারীরা স্পিড ও দ্রুত সাপোর্ট দেখে রেটিং দিতে পারবেন।',
                      'Local WiFi/ISP providers can register here, and users can rate speed, uptime & quick support.',
                    ),
                    actionLabel: context.tr('WiFi অ্যাকাউন্ট খুলুন', 'Register WiFi Provider'),
                    onAction: () => _openRegisterIspDialog(context),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: filtered.length,
                    itemBuilder: (context, idx) {
                      final isp = filtered[idx];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const CircleAvatar(
                                    backgroundColor: AppColors.primaryLight,
                                    child: Icon(Icons.wifi_rounded, color: AppColors.primary, size: 20),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(isp.companyName, style: AppTextStyles.headingSmall),
                                        Text('${isp.coverageArea}, ${isp.district}', style: AppTextStyles.bodySmall),
                                      ],
                                    ),
                                  ),
                                  if (isp.reviews.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.star_rounded, size: 15, color: Colors.amber),
                                          const SizedBox(width: 3),
                                          Text(
                                            isp.overallRating.toStringAsFixed(1),
                                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              if (isp.packageSummary.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  isp.packageSummary,
                                  style: const TextStyle(fontSize: 12.5, color: AppColors.primary, fontWeight: FontWeight.w600),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: isp.reviews.isEmpty
                                    ? Text(
                                        context.tr('এখনো কোনো রেটিং নেই — প্রথম রেটিং দিন!', 'No ratings yet — rate this ISP!'),
                                        style: AppTextStyles.bodySmall,
                                      )
                                    : Wrap(
                                        spacing: 10,
                                        runSpacing: 4,
                                        children: [
                                          Text(
                                            context.tr('গতি: ${isp.avgSpeed.toStringAsFixed(1)}★', 'Speed: ${isp.avgSpeed.toStringAsFixed(1)}★'),
                                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                          ),
                                          Text(
                                            context.tr('সাপোর্ট: ${isp.avgSupport.toStringAsFixed(1)}★', 'Support: ${isp.avgSupport.toStringAsFixed(1)}★'),
                                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                          ),
                                          Text(
                                            context.tr('মান: ${isp.avgValue.toStringAsFixed(1)}★', 'Value: ${isp.avgValue.toStringAsFixed(1)}★'),
                                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                          ),
                                        ],
                                      ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.star_outline_rounded, size: 16),
                                      label: Text(context.tr('রেটিং দিন', 'Rate ISP')),
                                      onPressed: () => _openRateIspDialog(context, isp),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.forum_outlined, size: 16),
                                      label: Text(context.tr('আলোচনা', 'Discuss')),
                                      onPressed: () => PostCommentsSheet.show(
                                        context,
                                        targetId: 'wifi_${isp.id}',
                                        title: isp.companyName,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      icon: const Icon(Icons.call_rounded, size: 16),
                                      label: Text(context.tr('কল করুন', 'Call')),
                                      onPressed: () => ContactShareHelper.callPhone(isp.phoneNumber),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF25D366),
                                        foregroundColor: Colors.white,
                                      ),
                                      icon: const Icon(Icons.chat_rounded, size: 16),
                                      label: const Text('WhatsApp'),
                                      onPressed: () => ContactShareHelper.openWhatsApp(
                                        rawPhone: isp.phoneNumber,
                                        message: 'আসসালামু আলাইকুম, ToLate অ্যাপ থেকে আপনার WiFi সংযোগ সম্পর্কে জানতে চাচ্ছি।',
                                      ),
                                    ),
                                  ),
                                ],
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
