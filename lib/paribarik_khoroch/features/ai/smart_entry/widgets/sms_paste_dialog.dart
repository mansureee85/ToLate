import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../expense/presentation/screens/expense_entry_screen.dart';
import '../../../income/presentation/screens/add_income_screen.dart';

class SmsPasteDialog {
  static Future<void> show(BuildContext context) async {
    final ctrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.sms_outlined, color: AppColors.primary, size: 22),
            SizedBox(width: 8),
            Text('SMS পেস্ট AI', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'ব্যাংক, ক্রেডিট কার্ড, বিকাশ বা নগদের SMS কপি করে এখানে পেস্ট করুন:',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'যেমন: BDT 1,250.00 debited from BRAC Bank Card at Shwapno...',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.content_paste, size: 17),
              label: const Text('Clipboard থেকে পেস্ট করুন'),
              onPressed: () async {
                final data = await Clipboard.getData(Clipboard.kTextPlain);
                if (data?.text != null && data!.text!.isNotEmpty) {
                  ctrl.text = data.text!;
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          FilledButton.icon(
            icon: const Icon(Icons.auto_awesome, size: 17),
            label: const Text('পড়ে এন্ট্রি খুলুন'),
            onPressed: () {
              final raw = ctrl.text.trim();
              if (raw.isEmpty) return;
              Navigator.pop(ctx);
              _parseAndRoute(context, raw);
            },
          ),
        ],
      ),
    );
  }

  static void _parseAndRoute(BuildContext context, String raw) {
    final lower = raw.toLowerCase();
    final amtMatch = RegExp(
      r'(?:bdt|tk\.?|taka|৳)\s*([\d,]+(?:\.\d{1,2})?)|([\d,]+(?:\.\d{1,2})?)\s*(?:bdt|tk\.?|taka|৳)',
      caseSensitive: false,
    ).firstMatch(raw);
    final numStr = (amtMatch?.group(1) ?? amtMatch?.group(2) ?? '').replaceAll(',', '');
    final amount = double.tryParse(numStr) ?? 0.0;

    String? source;
    if (lower.contains('brac')) {
      source = AppConstants.cardBrac;
    } else if (lower.contains('meghna')) {
      source = AppConstants.cardMeghna;
    } else if (lower.contains('pubali')) {
      source = AppConstants.accountPubaliBank;
    } else if (lower.contains('bkash') || lower.contains('বিকাশ')) {
      source = AppConstants.accountBkash;
    } else if (lower.contains('nagad') || lower.contains('নগদ')) {
      source = AppConstants.accountNagad;
    } else if (lower.contains('rocket') || lower.contains('রকেট')) {
      source = AppConstants.accountRocket;
    }

    final isCredit = lower.contains('credited') ||
        lower.contains('received tk') ||
        lower.contains('cash in') ||
        lower.contains('you have received');

    if (isCredit && !lower.contains('credit card')) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AddIncomeScreen()));
      return;
    }

    final merchantMatch = RegExp(r'(?:at|to|merchant[:\s])\s*([A-Za-z0-9\s&\-.]{2,32})', caseSensitive: false).firstMatch(raw);
    final merchant = merchantMatch?.group(1)?.trim();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseEntryScreen(
          initialAmount: amount > 0 ? amount : null,
          initialPaidBy: source,
          initialItem: (merchant != null && merchant.isNotEmpty) ? merchant : 'SMS Transaction',
          initialNote: raw,
        ),
      ),
    );
  }
}
