import 'package:flutter/material.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../domain/event_expense_calculator.dart';
import '../screens/events_screen.dart';

class EventsSummaryCard extends StatelessWidget {
  final List<TransactionModel> allTransactions;
  const EventsSummaryCard({super.key, required this.allTransactions});

  @override
  Widget build(BuildContext context) {
    final monthEv = EventExpenseCalculator.calculate(allTransactions, period: EventPeriod.thisMonth);
    final yearEv = EventExpenseCalculator.calculate(allTransactions, period: EventPeriod.thisYear);
    final monthNet = monthEv.fold(0.0, (s, e) => s + e.netCost);
    final yearNet = yearEv.fold(0.0, (s, e) => s + e.netCost);
    const accent = Color(0xFF3949AB);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withOpacity(0.45), width: 1.4),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsScreen())),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              CircleAvatar(
                backgroundColor: accent.withOpacity(0.14),
                child: const Icon(Icons.event_note, color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('ইভেন্ট ও সফর (Events & Trips)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1A237E))),
                  const SizedBox(height: 3),
                  Text(
                    'মাস: ${CurrencyFormatter.format(monthNet)} • বছর: ${CurrencyFormatter.format(yearNet)} (${yearEv.length}টি ইভেন্ট)',
                    style: const TextStyle(fontSize: 11.5, color: accent, fontWeight: FontWeight.w600),
                  ),
                ]),
              ),
              const Icon(Icons.chevron_right, color: accent),
            ]),
          ),
        ),
      ),
    );
  }
}
