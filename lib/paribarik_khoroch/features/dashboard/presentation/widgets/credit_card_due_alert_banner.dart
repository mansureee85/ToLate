import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/notifications/credit_card_alarm_scheduler.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../credit_card/presentation/screens/card_payment_screen.dart';

class CreditCardDueAlertBanner extends StatelessWidget {
  final FinanceProvider finance;
  final DateTime? currentDate;

  const CreditCardDueAlertBanner({super.key, required this.finance, this.currentDate});

  @override
  Widget build(BuildContext context) {
    if (!finance.settings.notificationsEnabled || !finance.settings.cardReminderEnabled) {
      return const SizedBox.shrink();
    }

    final now = currentDate ?? DateTime.now();
    // Show ONLY on the exact calculated due date (Statement Date + 15 days)
    final dueCards = finance.creditCards.where((c) {
      if (c.totalOutstanding <= 0) return false;
      return CreditCardAlarmScheduler.isExactDueDate(
        date: now,
        statementDay: c.statementDay,
      );
    }).toList();
    if (dueCards.isEmpty) return const SizedBox.shrink();

    return Column(
      children: dueCards.map((card) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFDF2F2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.expenseRed.withOpacity(0.4), width: 1.2),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.expenseRed.withOpacity(0.12),
                child: const Icon(Icons.credit_card_off, color: AppColors.expenseRed, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'বিলম্ব ফি সতর্কতা: ${card.name}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.expenseRed),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'বকেয়া: ${CurrencyFormatter.format(card.totalOutstanding)} • আজ শেষ তারিখ (${now.day} তারিখ)',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.cardIndigo,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => CardPaymentScreen(card: card)),
                  );
                },
                child: const Text('বিল দিন', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
