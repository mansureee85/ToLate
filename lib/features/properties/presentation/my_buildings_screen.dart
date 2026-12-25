import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/property_repository.dart';
import 'building_setup_screen.dart';
import 'widgets/quick_rent_from_building_sheet.dart';

/// "আমার ভবন / মেস প্রোফাইল" — Displays saved buildings with every floor's
/// saved flats/rooms so owners can rent out any exact unit in 1 tap.
class MyBuildingsScreen extends StatelessWidget {
  const MyBuildingsScreen({super.key});

  void _openSetupScreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const BuildingSetupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthRepository>().currentUser;
    final propRepo = context.watch<PropertyRepository>();
    final buildings =
        user != null ? propRepo.getBuildingsForOwner(user.id) : const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('আমার ভবন / মেস প্রোফাইল', 'My Buildings / Mess')),
      ),
      floatingActionButton: user != null
          ? FloatingActionButton.extended(
              onPressed: () => _openSetupScreen(context),
              icon: const Icon(Icons.add_home_work_rounded),
              label: Text(context.tr('নতুন ভবন সেটআপ', 'Setup Building')),
            )
          : null,
      body: buildings.isEmpty
          ? AppEmptyState(
              icon: Icons.apartment_rounded,
              title: 'কোনো ভবন বা মেস সেভ করা নেই',
              message:
                  'আপনার ভবন বা মেসের প্রতিটি তলা, ফ্ল্যাট/রুম, ওয়াশরুম ও বারান্দার বিবরণ একবার সেটআপ করুন—এরপর ১-ক্লিকে যেকোনো ফ্ল্যাট বা রুম ভাড়া দিন!',
              actionLabel: user != null ? 'প্রথম ভবন সেটআপ করুন' : null,
              onAction: user != null ? () => _openSetupScreen(context) : null,
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: buildings.length,
              itemBuilder: (context, index) {
                final b = buildings[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: AppColors.primaryLight,
                              child: Icon(Icons.apartment_rounded, color: AppColors.primary),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    b.buildingName ?? 'আবাসিক ভবন',
                                    style: AppTextStyles.headingSmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${b.buildingType} • মোট ${b.totalFloors} তলা',
                                    style: AppTextStyles.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: context.tr('ভবন মুছে ফেলুন', 'Delete Building'),
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(ctx.tr('ভবন মুছে ফেলবেন?', 'Delete Building?')),
                                    content: Text(
                                      ctx.tr(
                                        '"${b.buildingName ?? 'আবাসিক ভবন'}" ভবনটি আপনার তালিকা থেকে মুছে ফেলা হবে।',
                                        'Remove "${b.buildingName ?? 'Building'}" from your saved buildings?',
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx, false),
                                        child: Text(ctx.tr('বাতিল', 'Cancel')),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.error,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: Text(ctx.tr('মুছে ফেলুন', 'Delete')),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed == true && context.mounted) {
                                  await context.read<PropertyRepository>().deleteBuilding(b.id);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(context.trRead(
                                          'ভবনটি সফলভাবে মুছে ফেলা হয়েছে।',
                                          'Building deleted.',
                                        )),
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '📍 ${b.area}, ${b.upazilaThana}, ${b.district}',
                          style: AppTextStyles.bodySmall,
                        ),
                        if (b.unitTemplates.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'সেভ করা ফ্ল্যাট / রুম (ট্যাপ করেই ভাড়া দিন):',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: b.unitTemplates.map((u) {
                              final shortSpec = u.seatCount != null
                                  ? '${u.seatCount} সিট, ${u.bathrooms} বাথ'
                                  : '${u.bedrooms} বেড, ${u.bathrooms} বাথ, ${u.balconies} বারান্দা';
                              return ActionChip(
                                backgroundColor: AppColors.surfaceVariant,
                                avatar: const Icon(Icons.flash_on_rounded, size: 15, color: AppColors.accent),
                                label: Text(
                                  '${u.floorLabelBn} • ${u.unitLabel} ($shortSpec)',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                onPressed: () => QuickRentFromBuildingSheet.show(
                                  context,
                                  b,
                                  preselectedUnit: u,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.flash_on_rounded, size: 18),
                            label: const Text('অন্য ফ্লোর / রুম দ্রুত ভাড়া দিন'),
                            onPressed: () =>
                                QuickRentFromBuildingSheet.show(context, b),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
