import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../data/repositories/property_repository.dart';
import '../../feed/presentation/widgets/property_feed_card.dart';

class SavedSearchesScreen extends StatelessWidget {
  const SavedSearchesScreen({super.key});

  void _openCreateAlertDialog(BuildContext context) {
    final areaCtrl = TextEditingController();
    final districtCtrl = TextEditingController();
    final maxPriceCtrl = TextEditingController();
    PropertyIntent intent = PropertyIntent.flatRent;
    String tenantPref = 'যেকোনো';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('নতুন সার্চ অ্যালার্ট সেভ করুন'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppLabeledField(
                  label: 'ক্যাটাগরি',
                  child: DropdownButtonFormField<PropertyIntent>(
                    isExpanded: true,
                    value: intent,
                    decoration: AppLabeledField.decoration(),
                    items: const [
                      PropertyIntent.flatRent,
                      PropertyIntent.houseRent,
                      PropertyIntent.messSeat,
                      PropertyIntent.roomRent,
                      PropertyIntent.sublet,
                      PropertyIntent.landSale,
                      PropertyIntent.flatSale,
                    ]
                        .map((e) => DropdownMenuItem(value: e, child: Text(e.displayNameBn)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => intent = v);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: 'জেলা / মহানগর',
                  child: TextField(
                    controller: districtCtrl,
                    decoration: AppLabeledField.decoration(hint: 'যেমন: রাজশাহী, ঢাকা'),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: 'এলাকা / মহল্লা',
                  child: TextField(
                    controller: areaCtrl,
                    decoration: AppLabeledField.decoration(hint: 'যেমন: সাহেব বাজার, ধানমন্ডি'),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: 'সর্বোচ্চ বাজেট (টাকা)',
                  child: TextField(
                    controller: maxPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: AppLabeledField.decoration(hint: 'যেমন: 12000'),
                  ),
                ),
                if (intent.isRental) ...[
                  const SizedBox(height: 12),
                  AppLabeledField(
                    label: 'ভাড়াটিয়ার ধরন',
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: tenantPref,
                      decoration: AppLabeledField.decoration(),
                      items: const ['যেকোনো', 'ফ্যামিলি', 'ব্যাচেলর', 'ছাত্রী / কর্মজীবী নারী']
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (v) => setDialogState(() => tenantPref = v ?? 'যেকোনো'),
                    ),
                  ),
                ],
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
                final district = districtCtrl.text.trim();
                final area = areaCtrl.text.trim();
                final maxPrice = double.tryParse(maxPriceCtrl.text.trim());
                final titleParts = [
                  intent.displayNameBn,
                  if (area.isNotEmpty) area,
                  if (district.isNotEmpty) district,
                  if (maxPrice != null) 'সর্বোচ্চ ৳${maxPrice.toInt()}',
                ];

                await context.read<PropertyRepository>().saveSearchAlert(
                      title: titleParts.join(' • '),
                      intent: intent,
                      district: district.isNotEmpty ? district : null,
                      area: area.isNotEmpty ? area : null,
                      maxPrice: maxPrice,
                      tenantPreference: intent.isRental ? tenantPref : null,
                    );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('সার্চ অ্যালার্ট সংরক্ষিত হয়েছে! মিল পাওয়া গেলেই এখানে দেখাবে।'),
                      backgroundColor: AppColors.primary,
                    ),
                  );
                }
              },
              child: const Text('সেভ করুন'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final propertyRepo = context.watch<PropertyRepository>();
    final favorites = propertyRepo.favoriteListings;
    final alerts = propertyRepo.savedAlerts;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('সংরক্ষিত ও অ্যালার্ট', 'Saved & Alerts')),
          bottom: TabBar(
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: context.tr('পছন্দের বাসা (${favorites.length})', 'Saved (${favorites.length})')),
              Tab(text: context.tr('সার্চ অ্যালার্ট (${alerts.length})', 'Alerts (${alerts.length})')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Favorite Listings
            favorites.isEmpty
                ? AppEmptyState(
                    icon: Icons.favorite_border_rounded,
                    title: 'পছন্দের তালিকায় কোনো প্রপার্টি নেই',
                    message:
                        'হোম ফিড অথবা সার্চ রেজাল্ট থেকে আপনার পছন্দের ফ্ল্যাটে হার্ট আইকন চাপুন।',
                    actionLabel: 'বিজ্ঞাপন খুঁজুন',
                    onAction: () => context.go(RouteNames.home),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: favorites.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = favorites[index];
                      return PropertyFeedCard(
                        listing: item,
                        isFavorite: true,
                        onFavoriteToggle: () => propertyRepo.toggleFavorite(item.id),
                        onTap: () => context.push('/property/${item.id}'),
                      );
                    },
                  ),

            // Tab 2: Saved Search Alerts
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.notifications_active_outlined, size: 18),
                      label: const Text('নতুন সার্চ অ্যালার্ট তৈরি করুন'),
                      onPressed: () => _openCreateAlertDialog(context),
                    ),
                  ),
                ),
                Expanded(
                  child: alerts.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.notifications_paused_outlined,
                          title: 'কোনো সার্চ অ্যালার্ট নেই',
                          message:
                              'পছন্দের এলাকা ও বাজেট সেভ করে রাখুন—নতুন বাসা পোস্ট হলেই সাথে সাথে দেখতে পাবেন।',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: alerts.length,
                          itemBuilder: (context, index) {
                            final alert = alerts[index];
                            final matches =
                                propertyRepo.getMatchingListingsForAlert(alert);

                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.primaryLight,
                                  child: Text(
                                    '${matches.length}',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  alert.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                subtitle: Text(
                                  matches.isEmpty
                                      ? 'এখনো কোনো নতুন মিল পাওয়া যায়নি'
                                      : '${matches.length}টি বিজ্ঞাপন মিলেছে — দেখতে ট্যাপ করুন',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: matches.isNotEmpty
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                                  onPressed: () => propertyRepo.deleteSearchAlert(alert.id),
                                ),
                                onTap: () {
                                  final params = <String, String>{};
                                  if (alert.intent != null) {
                                    params['intent'] = alert.intent!.name;
                                  }
                                  if (alert.district != null) {
                                    params['district'] = alert.district!;
                                  }
                                  if (alert.area != null) {
                                    params['area'] = alert.area!;
                                  }
                                  if (alert.maxPrice != null) {
                                    params['maxPrice'] =
                                        alert.maxPrice!.toInt().toString();
                                  }
                                  final uri = Uri(
                                    path: RouteNames.searchResults,
                                    queryParameters: params,
                                  );
                                  context.push(uri.toString());
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
