import 'package:flutter/material.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../domain/charity_calculator.dart';
import '../screens/charity_screen.dart';
import 'add_charity_dialog.dart';

class CharitySummaryCard extends StatelessWidget {
  final List<TransactionModel> allTransactions;
  const CharitySummaryCard({super.key, required this.allTransactions});

  @override
  Widget build(BuildContext context) {
    final s = CharityCalculator.calculate(allTransactions);
    const accent = Color(0xFF00796B);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withOpacity(0.45), width: 1.4),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CharityScreen())),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              CircleAvatar(
                backgroundColor: accent.withOpacity(0.14),
                child: const Icon(Icons.volunteer_activism, color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('দান ও সাদাকা (Charity)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF004D40))),
                  const SizedBox(height: 3),
                  Text(
                    'আজ: ${CurrencyFormatter.format(s.todayTotal)} • মাস: ${CurrencyFormatter.format(s.monthTotal)} • বছর: ${CurrencyFormatter.format(s.yearTotal)}',
                    style: const TextStyle(fontSize: 11.5, color: accent, fontWeight: FontWeight.w600),
                  ),
                ]),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle, color: accent, size: 28),
                tooltip: 'দান যোগ করুন',
                onPressed: () => AddCharityDialog.show(context),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
