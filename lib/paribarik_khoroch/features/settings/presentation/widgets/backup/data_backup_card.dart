import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';

class DataBackupCard extends StatelessWidget {
  final String formattedBackupTime;
  final bool isBackingUp;
  final VoidCallback onBackup;

  const DataBackupCard({
    super.key,
    required this.formattedBackupTime,
    required this.isBackingUp,
    required this.onBackup,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.cloud_done, color: AppColors.incomeGreen),
                SizedBox(width: 8),
                Text('Data Backup (হিসাবের ব্যাকআপ নেওয়া)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'শেষ ব্যাকআপ: $formattedBackupTime',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: isBackingUp ? null : onBackup,
              icon: const Icon(Icons.download),
              label: const Text('Create Backup (ব্যাকআপ তৈরি করুন)'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}

