import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/credit_card_model.dart';
import '../widgets/credit_card_item_card.dart';
import 'card_payment_screen.dart';
import 'cash_advance_screen.dart';

class CreditCardsScreen extends StatelessWidget {
  const CreditCardsScreen({super.key});

  static void showEditCardDialog(BuildContext context, CreditCardModel card) {
    final nameController = TextEditingController(text: card.name);
    final limitController = TextEditingController(text: card.creditLimit.toStringAsFixed(0));
    final statementDayController = TextEditingController(text: card.statementDay.toString());
    final openingController = TextEditingController(text: card.openingOutstanding.toStringAsFixed(0));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'কার্ড এডিট: ${card.name}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(height: 16),

              // 1. Card Name
              const Text('কার্ডের নাম (Card Name)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  hintText: 'যেমন: BRAC Bank Credit Card',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // 2. Credit Limit
              const Text('ক্রেডিট লিমিট / কার্ডের সীমা (৳)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 2),
              const Text(
                'ব্যাংক থেকে অনুমোদিত মোট খরচের সর্বোচ্চ সীমা',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: limitController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  hintText: 'যেমন: 100000',
                  prefixText: '৳ ',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // 3. Statement Date (Due Date auto-calculates +15 days each month)
              const Text('স্টেটমেন্ট তারিখ (Monthly Statement Date)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 2),
              const Text(
                'প্রতি মাসের কত তারিখে স্টেটমেন্ট তৈরি হয় (যেমন: ১৫ বা ২২ তারিখ) — এর ১৫ দিন পর ডিউ ডেট অটো হিসাব হবে',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: statementDayController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'যেমন: 22',
                  suffixText: 'তারিখ',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              // 4. Opening Outstanding
              const Text('পূর্বের বকেয়া দেনা (Opening Outstanding)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 2),
              const Text(
                'অ্যাপ ব্যবহারের আগে কার্ডে কোনো বিল বাকি থাকলে লিখুন, না থাকলে ০ রাখুন',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: openingController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  hintText: '0',
                  prefixText: '৳ ',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 20),

              // Save button
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () async {
                  final newName = nameController.text.trim();
                  final newLimit = double.tryParse(limitController.text.trim()) ?? card.creditLimit;
                  final newStmtDay = (int.tryParse(statementDayController.text.trim()) ?? card.statementDay).clamp(1, 28);
                  final now = DateTime.now();
                  final autoDue = DateTime(now.year, now.month, newStmtDay).add(const Duration(days: 15));
                  final newOpening = double.tryParse(openingController.text.trim()) ?? card.openingOutstanding;

                  final finance = context.read<FinanceProvider>();
                  await finance.updateCreditCard(
                    card.copyWith(
                      name: newName.isNotEmpty ? newName : card.name,
                      creditLimit: newLimit,
                      statementDay: newStmtDay,
                      dueDay: autoDue.day,
                      openingOutstanding: newOpening,
                    ),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text(
                  'Save Changes (সংরক্ষণ করুন)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<CreditCardModel?> showAddCardDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final limitController = TextEditingController(text: '100000');
    final stmtDayController = TextEditingController(text: '15');
    final openingController = TextEditingController(text: '0');

    return showModalBottomSheet<CreditCardModel>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'নতুন ক্রেডিট কার্ড যুক্ত করুন',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(height: 16),
              const Text('কার্ড / ব্যাংকের নাম *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  hintText: 'যেমন: City Bank Amex / BRAC Visa / EBL',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),
              const Text('ক্রেডিট লিমিট (৳)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(
                controller: limitController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  hintText: '100000',
                  prefixText: '৳ ',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),
              const Text('স্টেটমেন্ট তারিখ (১-২৮)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(
                controller: stmtDayController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: '15',
                  suffixText: 'তারিখ',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),
              const Text('পূর্বের বকেয়া (যদি থাকে, নাহলে ০)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(
                controller: openingController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  hintText: '0',
                  prefixText: '৳ ',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.add_card),
                label: const Text(
                  'কার্ড যুক্ত করুন (Save Card)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('অনুগ্রহ করে কার্ডের নাম লিখুন')),
                    );
                    return;
                  }
                  final limit = double.tryParse(limitController.text.trim()) ?? 100000.0;
                  final stmtDay = (int.tryParse(stmtDayController.text.trim()) ?? 15).clamp(1, 28);
                  final now = DateTime.now();
                  final autoDue = DateTime(now.year, now.month, stmtDay).add(const Duration(days: 15));
                  final opening = double.tryParse(openingController.text.trim()) ?? 0.0;

                  final card = CreditCardModel(
                    id: 'card_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    creditLimit: limit > 0 ? limit : 100000.0,
                    statementDay: stmtDay,
                    dueDay: autoDue.day,
                    openingOutstanding: opening > 0 ? opening : 0.0,
                  );
                  await context.read<FinanceProvider>().addCreditCard(card);
                  if (ctx.mounted) Navigator.pop(ctx, card);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final cards = finance.creditCards;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ক্রেডিট কার্ড (Credit Cards)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_card),
            tooltip: 'নতুন কার্ড যুক্ত করুন',
            onPressed: () => showAddCardDialog(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_card),
        label: const Text('নতুন কার্ড'),
        onPressed: () => showAddCardDialog(context),
      ),
      body: cards.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.credit_card_off_outlined, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    const Text(
                      'এখনো কোনো ক্রেডিট কার্ড যুক্ত করা হয়নি',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'আপনার ব্যাংকের ক্রেডিট কার্ড যুক্ত করে লিমিট, স্টেটমেন্ট, ক্যাশ অ্যাডভান্স ও বিল পরিশোধের হিসাব রাখুন।',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                      icon: const Icon(Icons.add_card),
                      label: const Text('নতুন ক্রেডিট কার্ড যুক্ত করুন'),
                      onPressed: () => showAddCardDialog(context),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              child: Column(
                children: cards.map((card) {
                  return CreditCardItemCard(
                    card: card,
                    onEdit: () => showEditCardDialog(context, card),
                    onPay: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => CardPaymentScreen(card: card)),
                      );
                    },
                    onCashAdvance: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => CashAdvanceScreen(card: card)),
                      );
                    },
                  );
                }).toList(),
              ),
            ),
    );
  }
}

