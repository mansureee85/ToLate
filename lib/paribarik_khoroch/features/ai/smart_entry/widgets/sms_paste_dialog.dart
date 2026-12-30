import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/gemini_ai_service.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../expense/presentation/screens/expense_entry_screen.dart';
import '../../../income/presentation/screens/add_income_screen.dart';
import '../../voice/voice_split_parser.dart';

class SmsPasteDialog {
  static Future<void> show(BuildContext context) async {
    final ctrl = TextEditingController();
    bool isParsing = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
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
                'ব্যাংক, ক্রেডিট কার্ড, বিকাশ, নগদ বা পেমেন্ট SMS কপি করে এখানে পেস্ট করুন:',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                maxLines: 5,
                enabled: !isParsing,
                decoration: const InputDecoration(
                  hintText: 'যেমন: Payment of Tk 586.00 to Shurjomukhi Limited is successful...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.content_paste, size: 17),
                label: const Text('Clipboard থেকে পেস্ট করুন'),
                onPressed: isParsing
                    ? null
                    : () async {
                        final data = await Clipboard.getData(Clipboard.kTextPlain);
                        if (data?.text != null && data!.text!.isNotEmpty) {
                          ctrl.text = data.text!;
                        }
                      },
              ),
              if (isParsing) ...[
                const SizedBox(height: 12),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 10),
                    Text('Gemini AI মেসেজ বিশ্লেষণ করছে...', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: isParsing ? null : () => Navigator.pop(ctx),
              child: const Text('বাতিল'),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.auto_awesome, size: 17),
              label: const Text('পড়ে এন্ট্রি খুলুন'),
              onPressed: isParsing
                  ? null
                  : () async {
                      final raw = ctrl.text.trim();
                      if (raw.isEmpty) return;
                      setDialogState(() => isParsing = true);
                      await _parseAndRoute(context, ctx, raw);
                    },
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _parseAndRoute(BuildContext parentContext, BuildContext dialogCtx, String raw) async {
    final lower = raw.toLowerCase();
    final isCredit = (lower.contains('credited') ||
            lower.contains('received tk') ||
            lower.contains('cash in') ||
            lower.contains('you have received')) &&
        !lower.contains('credit card');

    if (isCredit) {
      if (dialogCtx.mounted) Navigator.pop(dialogCtx);
      if (parentContext.mounted) {
        Navigator.push(parentContext, MaterialPageRoute(builder: (_) => const AddIncomeScreen()));
      }
      return;
    }

    // 1. Clean regex fallback values (never cuts mid-word!)
    final amtMatch = RegExp(
      r'(?:bdt|tk\.?|taka|৳)\s*([\d,]+(?:\.\d{1,2})?)|([\d,]+(?:\.\d{1,2})?)\s*(?:bdt|tk\.?|taka|৳)',
      caseSensitive: false,
    ).firstMatch(raw);
    final numStr = (amtMatch?.group(1) ?? amtMatch?.group(2) ?? '').replaceAll(',', '');
    double amount = double.tryParse(numStr) ?? 0.0;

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

    final merchantMatch = RegExp(
      r'(?:to|at|merchant[:\s])\s*([A-Za-z0-9][A-Za-z0-9\s&\-.]{1,40}?)(?=\s+(?:is|has|was|on|at|via|from|for|ref|trx|txnid|bal|fee|charge|successful|completed)\b|[.,;\n]|$)',
      caseSensitive: false,
    ).firstMatch(raw);
    String? item = merchantMatch?.group(1)?.trim();
    String? category;
    String? forWhom;

    // 2. Smart Gemini AI parsing for accurate merchant, category, paidBy & forWhom
    try {
      final finance = parentContext.read<FinanceProvider>();
      final accounts = [
        ...finance.accounts.map((a) => a.name),
        ...finance.creditCards.map((c) => c.name),
      ];
      final members = finance.familyMembers.map((m) => m.name).toList();
      final ai = await GeminiAiService.parseVoiceExpense(
        promptText: 'Parse this Bangladeshi bank/MFS/payment SMS cleanly (extract clean merchant name without trailing words like "is successful", exact paidBy account, accurate category, and family member if mentioned): $raw',
        familyMembers: members,
        availableAccounts: accounts,
      );
      if (ai != null) {
        final aiAmt = (ai['amount'] is num) ? (ai['amount'] as num).toDouble() : 0.0;
        if (aiAmt > 0) amount = aiAmt;
        final aiItem = ai['item']?.toString().trim();
        if (aiItem != null && aiItem.isNotEmpty) item = aiItem;
        final aiCat = ai['category']?.toString().trim();
        if (aiCat != null && aiCat.isNotEmpty) category = aiCat;
        final aiPaid = ai['paidBy']?.toString().trim();
        if (source == null && aiPaid != null && aiPaid.isNotEmpty) source = aiPaid;
        final aiFor = ai['forWhom']?.toString().trim();
        if (aiFor != null && aiFor.isNotEmpty) {
          forWhom = (aiFor == 'Family' || aiFor == 'Office') ? aiFor : VoiceSplitParser.normalizeMemberName(aiFor);
        }
      }
    } catch (_) {}

    if (forWhom == null || forWhom == 'Family') {
      final mentioned = VoiceSplitParser.detectMentionedMembers(raw);
      if (mentioned.isNotEmpty) forWhom = mentioned.first;
    }

    if (dialogCtx.mounted) Navigator.pop(dialogCtx);
    if (parentContext.mounted) {
      Navigator.push(
        parentContext,
        MaterialPageRoute(
          builder: (_) => ExpenseEntryScreen(
            initialAmount: amount > 0 ? amount : null,
            initialPaidBy: source,
            initialCategory: category,
            initialForWhom: forWhom,
            initialItem: (item != null && item.isNotEmpty) ? item : 'SMS Payment',
            initialNote: raw,
          ),
        ),
      );
    }
  }
}
