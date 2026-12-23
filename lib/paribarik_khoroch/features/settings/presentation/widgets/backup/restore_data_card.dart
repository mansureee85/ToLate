import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';

class RestoreDataCard extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onRestore;

  const RestoreDataCard({
    super.key,
    required this.controller,
    required this.onRestore,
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
                Icon(Icons.restore, color: AppColors.expenseRed),
                SizedBox(width: 8),
                Text('Restore from Backup', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Paste valid exported backup JSON to restore all accounts, loans, and ledger entries.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Paste backup JSON here...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRestore,
              icon: const Icon(Icons.warning_amber),
              label: const Text('Restore Data (With Warning)'),
              style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            ),
          ],
        ),
      ),
    );
  }
}

