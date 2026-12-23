import 'package:flutter/material.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';

class AdminPinDialog {
  static void show(BuildContext context, FinanceProvider finance) {
    final pinController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.security, color: Colors.deepPurple, size: 22),
            SizedBox(width: 8),
            Text('অ্যাডমিন ভেরিফিকেশন', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'মানসুর রহমান হিসেবে প্রবেশ করতে অ্যাডমিন পিন (PIN) দিন:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinController,
              obscureText: true,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Admin PIN (Default: 1234)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.password),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.deepPurple),
            onPressed: () {
              final pin = pinController.text.trim();
              if (pin == finance.settings.adminPin) {
                Navigator.pop(ctx);
                finance.updateSettings(finance.settings.copyWith(activeUser: AppConstants.userMansur));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('স্বাগতম মানসুর রহমান! অ্যাডমিন ও অফিস এক্সেস চালু হয়েছে।')),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ভুল পিন! মানসুর হিসেবে লগইন সম্ভব নয়।'), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text('লগইন করুন'),
          ),
        ],
      ),
    );
  }
}

