import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';

class FreshStartResetCard extends StatelessWidget {
  final VoidCallback onReset;

  const FreshStartResetCard({super.key, required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.delete_forever, color: AppColors.expenseRed),
                SizedBox(width: 8),
                Text('Fresh Start / সব ডাটা রিসেট', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.expenseRed)),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Wipe all transactions, loans, debts, receivables, and reset wallet balances to ৳0. Use this if you want to input all your records cleanly yourself.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.cleaning_services, color: AppColors.expenseRed),
              label: const Text('Reset Everything (নতুন করে শুরু করুন)', style: TextStyle(color: AppColors.expenseRed)),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.expenseRed)),
            ),
          ],
        ),
      ),
    );
  }
}

