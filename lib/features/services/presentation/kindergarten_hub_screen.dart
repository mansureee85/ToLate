import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/community_hub_repository.dart';
import '../../feed/presentation/widgets/post_comments_sheet.dart';
import '../../reviews/presentation/widgets/star_rating_selector.dart';

/// Area-wise Kindergarten & Pre-School Parent Discussion Hub.
/// Parents can list local kindergartens and share Pros, Cons, Ratings & Comments.
class KindergartenHubScreen extends StatefulWidget {
  const KindergartenHubScreen({super.key});

  @override
  State<KindergartenHubScreen> createState() => _KindergartenHubScreenState();
}

class _KindergartenHubScreenState extends State<KindergartenHubScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openAddKindergartenDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final districtCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final feeCtrl = TextEditingController();
    String medium = 'বাংলা ও ইংলিশ ভার্সন';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(ctx.tr('নতুন কিন্ডারগার্টেন যুক্ত করুন', 'Add Local Kindergarten')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppLabeledField(
                  label: ctx.tr('কিন্ডারগার্টেন / স্কুলের নাম', 'Kindergarten / School Name'),
                  child: TextField(
                    controller: nameCtrl,
                    decoration: AppLabeledField.decoration(
                      hint: ctx.tr('যেমন: সানশাইন কিন্ডারগার্টেন', 'e.g. Sunshine Kindergarten'),
                    ),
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
                  label: ctx.tr('এলাকা / মহল্লা', 'Area / Neighborhood'),
                  child: TextField(
                    controller: areaCtrl,
                    decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: উপশহর / মিরপুর ১০', 'e.g. Uposhohor / Mirpur 10')),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('মিডিয়াম', 'Medium'),
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: medium,
                    decoration: AppLabeledField.decoration(),
                    items: const ['বাংলা মিডিয়াম', 'বাংলা ও ইংলিশ ভার্সন', 'ইংলিশ মিডিয়াম', 'ইসলামিক ও আধুনিক']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setDialogState(() => medium = v ?? medium),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('আনুমানিক মাসিক ফি (ঐচ্ছিক)', 'Approx Monthly Fee (Optional)'),
                  child: TextField(
                    controller: feeCtrl,
                    decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: ১,৫০০৳ - ২,৫০০৳', 'e.g. 1,500 - 2,500 BDT')),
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
                if (nameCtrl.text.trim().isEmpty || areaCtrl.text.trim().isEmpty) return;
                final user = context.read<AuthRepository>().currentUser;
                await context.read<CommunityHubRepository>().addKindergarten(
                      name: nameCtrl.text,
                      district: districtCtrl.text.trim().isEmpty ? 'বাংলাদেশ' : districtCtrl.text,
                      area: areaCtrl.text,
                      medium: medium,
                      monthlyFeeHint: feeCtrl.text,
                      addedByUserId: user?.id ?? 'guest',
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(ctx.tr('যুক্ত করুন', 'Add School')),
            ),
          ],
        ),
      ),
    );
  }

  void _openProsConsDialog(BuildContext context, KindergartenSchoolModel kg) {
    double rating = 4.5;
    final prosCtrl = TextEditingController();
    final consCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            ctx.tr('${kg.name} — অভিভাবক রিভিউ', '${kg.name} — Parent Review'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StarRatingSelector(
                  label: ctx.tr('সার্বিক মান ও নিরাপত্তা রেটিং', 'Overall Quality & Safety'),
                  rating: rating,
                  onRatingChanged: (v) => setDialogState(() => rating = v),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: ctx.tr('ভালো দিকসমূহ (Pros)', 'Good Points (Pros)'),
                  child: TextField(
                    controller: prosCtrl,
                    maxLines: 2,
                    decoration: AppLabeledField.decoration(
                      hint: ctx.tr('যেমন: শিক্ষকরা যত্নশীল, পরিবেশ নিরাপদ', 'e.g. Caring teachers, safe campus'),
                    ).copyWith(
                      suffixIcon: ctx.read<AiConfigService>().isVoiceEnabled
                          ? IconButton(
                              icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 19),
                              onPressed: () async {
                                final spoken = await VoiceInputSheet.dictateText(
                                  ctx,
                                  title: ctx.trRead('কিন্ডারগার্টেনের ভালো দিক বলুন', 'Speak Good Points (Pros)'),
                                  exampleHint: ctx.trRead('শিক্ষক, পড়াশোনা বা পরিবেশ নিয়ে বলুন', 'Share teachers, safety, or study quality'),
                                  fieldHint: 'Kindergarten pros review by parent',
                                  samplePhrases: const [
                                    'শিক্ষকরা খুবই যত্নশীল এবং পরিবেশ নিরাপদ',
                                    'ইংরেজি ও বাংলা দুইটাই সুন্দরভাবে শেখায়',
                                  ],
                                );
                                if (spoken != null && spoken.isNotEmpty) {
                                  prosCtrl.text = prosCtrl.text.trim().isEmpty
                                      ? spoken
                                      : '${prosCtrl.text.trim()} $spoken';
                                }
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('মন্দ দিক / উন্নতির জায়গা (Cons)', 'Cons / Areas to Improve'),
                  child: TextField(
                    controller: consCtrl,
                    maxLines: 2,
                    decoration: AppLabeledField.decoration(
                      hint: ctx.tr('যেমন: খেলার মাঠ ছোট বা ফি কিছুটা বেশি', 'e.g. Small playground or higher fees'),
                    ).copyWith(
                      suffixIcon: ctx.read<AiConfigService>().isVoiceEnabled
                          ? IconButton(
                              icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 19),
                              onPressed: () async {
                                final spoken = await VoiceInputSheet.dictateText(
                                  ctx,
                                  title: ctx.trRead('কিন্ডারগার্টেনের মন্দ দিক বলুন', 'Speak Cons / Improvements'),
                                  exampleHint: ctx.trRead('কোনো অসুবিধা বা উন্নতির জায়গা বলুন', 'Mention any issues or areas to improve'),
                                  fieldHint: 'Kindergarten cons review by parent',
                                  samplePhrases: const [
                                    'খেলার মাঠ একটু ছোট এবং যানজট থাকে',
                                    'মাসিক ফি তুলনামূলক কিছুটা বেশি',
                                  ],
                                );
                                if (spoken != null && spoken.isNotEmpty) {
                                  consCtrl.text = consCtrl.text.trim().isEmpty
                                      ? spoken
                                      : '${consCtrl.text.trim()} $spoken';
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
                if (prosCtrl.text.trim().isEmpty && consCtrl.text.trim().isEmpty) return;
                final user = context.read<AuthRepository>().currentUser;
                await context.read<CommunityHubRepository>().addKindergartenReview(
                      kindergartenId: kg.id,
                      authorUserId: user?.id ?? 'guest',
                      authorName: user?.displayName ?? ctx.trRead('অভিভাবক', 'Parent'),
                      rating: rating,
                      pros: prosCtrl.text,
                      cons: consCtrl.text,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(ctx.tr('রিভিউ দিন', 'Submit')),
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
        ? repo.kindergartens
        : repo.kindergartens
            .where((k) =>
                k.name.toLowerCase().contains(query) ||
                k.area.toLowerCase().contains(query) ||
                k.district.toLowerCase().contains(query))
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('এলাকার কিন্ডারগার্টেন আলোচনা', 'Area Kindergartens & Reviews')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddKindergartenDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('স্কুল যুক্ত করুন', 'Add School')),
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
                  'এলাকা বা কিন্ডারগার্টেনের নাম খুঁজুন...',
                  'Search by area or kindergarten name...',
                ),
                suffixIcon: context.watch<AiConfigService>().isVoiceEnabled
                    ? IconButton(
                        icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                        onPressed: () async {
                          final spoken = await VoiceInputSheet.dictateText(
                            context,
                            title: context.trRead('এলাকা বা কিন্ডারগার্টেনের নাম বলুন', 'Speak Area or Kindergarten Name'),
                            exampleHint: context.trRead('এলাকার নাম বলুন', 'Say neighborhood or school name'),
                            fieldHint: 'Search kindergarten by area in Bangladesh',
                            samplePhrases: const ['উপশহর', 'সাহেব বাজার', 'মিরপুর ১০', 'ধানমন্ডি'],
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
                    icon: Icons.school_outlined,
                    title: context.tr('এখনো কোনো কিন্ডারগার্টেন যুক্ত হয়নি', 'No Kindergartens Listed Yet'),
                    message: context.tr(
                      'আপনার এলাকার কিন্ডারগার্টেন যুক্ত করে ভালো ও মন্দ দিক আলোচনা করুন—অন্যান্য বাবা-মায়ের সিদ্ধান্ত নিতে সাহায্য করুন।',
                      'Add your area\'s kindergarten and share pros & cons to help other parents choose the best school.',
                    ),
                    actionLabel: context.tr('প্রথম কিন্ডারগার্টেন যুক্ত করুন', 'Add First Kindergarten'),
                    onAction: () => _openAddKindergartenDialog(context),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: filtered.length,
                    itemBuilder: (context, idx) {
                      final kg = filtered[idx];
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
                                    child: Icon(Icons.school_rounded, color: AppColors.primary, size: 20),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(kg.name, style: AppTextStyles.headingSmall),
                                        Text(
                                          '${kg.area}, ${kg.district}${kg.medium != null ? " • ${kg.medium}" : ""}',
                                          style: AppTextStyles.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (kg.reviews.isNotEmpty)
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
                                            kg.averageRating.toStringAsFixed(1),
                                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              if (kg.monthlyFeeHint != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  context.tr('মাসিক ফি: ${kg.monthlyFeeHint}', 'Monthly Fee: ${kg.monthlyFeeHint}'),
                                  style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                                ),
                              ],
                              if (kg.reviews.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                ...kg.reviews.take(2).map((rev) => Container(
                                      width: double.infinity,
                                      margin: const EdgeInsets.only(bottom: 6),
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceVariant,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${rev.authorName} • ${rev.rating.toStringAsFixed(1)}★',
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                          ),
                                          if (rev.pros.isNotEmpty)
                                            Text(
                                              '✅ ${context.tr("ভালো দিক", "Pros")}: ${rev.pros}',
                                              style: const TextStyle(fontSize: 12, color: AppColors.primaryDark),
                                            ),
                                          if (rev.cons.isNotEmpty)
                                            Text(
                                              '⚠️ ${context.tr("মন্দ দিক", "Cons")}: ${rev.cons}',
                                              style: TextStyle(fontSize: 12, color: Colors.red.shade800),
                                            ),
                                        ],
                                      ),
                                    )),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      icon: const Icon(Icons.rate_review_outlined, size: 16),
                                      label: Text(context.tr('ভালো/মন্দ লিখুন', 'Add Pros/Cons')),
                                      onPressed: () => _openProsConsDialog(context, kg),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.forum_outlined, size: 16),
                                      label: Text(context.tr('আলোচনা', 'Discuss')),
                                      onPressed: () => PostCommentsSheet.show(
                                        context,
                                        targetId: 'kg_${kg.id}',
                                        title: kg.name,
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
