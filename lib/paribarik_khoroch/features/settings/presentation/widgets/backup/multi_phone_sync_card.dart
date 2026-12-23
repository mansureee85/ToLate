import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/services/cloud_sync_service.dart';

class MultiPhoneSyncCard extends StatelessWidget {
  final TextEditingController controller;

  const MultiPhoneSyncCard({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.sync, color: AppColors.primary, size: 22),
                SizedBox(width: 8),
                Text(
                  'Multi-Phone Cloud Sync (একাধিক ফোনে সিঙ্ক)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'পরিবারের সব ফোনে একই Family Code দিলে সব ফোনের হিসাবের ডাটা স্বয়ংক্রিয়ভাবে ক্লাউড থেকে একে অন্যের ফোনে সিঙ্ক হয়ে যাবে।',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'Family Sync Code',
                hintText: 'e.g. family_mansur_2026',
                prefixIcon: const Icon(Icons.group, size: 20),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.save, color: AppColors.primary),
                  onPressed: () async {
                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    final code = controller.text.trim();
                    if (code.isNotEmpty) {
                      await CloudSyncService.instance.setFamilyCode(code);
                      scaffoldMessenger.showSnackBar(
                        SnackBar(content: Text('Family Code saved: $code')),
                      );
                    }
                  },
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  CloudSyncService.instance.isAvailable ? Icons.check_circle : Icons.info_outline,
                  size: 14,
                  color: CloudSyncService.instance.isAvailable ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 6),
                Text(
                  CloudSyncService.instance.isAvailable
                      ? 'Cloud Sync Active (ক্লাউড কানেক্টেড)'
                      : 'Cloud Ready (Firebase Configured)',
                  style: TextStyle(
                    fontSize: 11,
                    color: CloudSyncService.instance.isAvailable ? Colors.green : Colors.grey,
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

