import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/widgets/event_name_field.dart';
import '../../domain/event_expense_calculator.dart';
import '../widgets/event_action_dialogs.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});
  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  EventPeriod _period = EventPeriod.thisYear;

  Future<void> _showCreateEventDialog(BuildContext context, FinanceProvider finance) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নতুন ইভেন্ট তৈরি করুন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'ইভেন্টের নাম',
            hintText: 'যেমন: শারমিনের ফুফাতো ভাইয়ের বিয়ে',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('সেভ করুন')),
        ],
      ),
    );
    final name = ctrl.text.trim();
    if (ok == true && name.isNotEmpty) {
      await EventNameHelper.remember(finance, name);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ইভেন্ট সেভ হয়েছে: $name'), backgroundColor: Colors.indigo),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final allTx = finance.getAllTransactions();
    final savedNames = EventNameHelper.savedEvents(finance);
    final events = EventExpenseCalculator.calculate(allTx, period: _period, extraSavedEvents: savedNames);
    final suggestions = savedNames;
    final totalExp = events.fold(0.0, (s, e) => s + e.totalExpense);
    final totalRef = events.fold(0.0, (s, e) => s + e.totalRefund);
    final totalNet = (totalExp - totalRef).clamp(0.0, double.infinity);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ইভেন্ট ও সফর (Events)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'নতুন ইভেন্ট তৈরি করুন',
            onPressed: () => _showCreateEventDialog(context, finance),
          ),
          const SizedBox(width: 44),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF3949AB),
        onPressed: () => EventActionDialogs.showTagExistingExpenses(context, suggestions),
        icon: const Icon(Icons.event_note, color: Colors.white),
        label: const Text('ইভেন্টে খরচ যুক্ত করুন', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 80),
        children: [
          Wrap(spacing: 8, children: [
            ChoiceChip(label: const Text('এই মাস'), selected: _period == EventPeriod.thisMonth, onSelected: (_) => setState(() => _period = EventPeriod.thisMonth)),
            ChoiceChip(label: const Text('এই বছর'), selected: _period == EventPeriod.thisYear, onSelected: (_) => setState(() => _period = EventPeriod.thisYear)),
            ChoiceChip(label: const Text('সব সময়'), selected: _period == EventPeriod.allTime, onSelected: (_) => setState(() => _period = EventPeriod.allTime)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _box('মোট খরচ', totalExp, Colors.indigo)),
            const SizedBox(width: 8),
            Expanded(child: _box('রিফান্ড', totalRef, AppColors.incomeGreen)),
            const SizedBox(width: 8),
            Expanded(child: _box('নিট খরচ', totalNet, AppColors.expenseRed)),
          ]),
          const SizedBox(height: 14),
          if (events.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text('এই সময়কালে কোনো ইভেন্ট খরচ নেই।\nনিচের বাটন চাপুন অথবা ভয়েস/খরচ এন্ট্রিতে ইভেন্টের নাম দিন।', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary))),
            )
          else
            ...events.map((ev) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.indigo.withOpacity(0.25))),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                title: Text(ev.eventName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                subtitle: Text('${DateFormatter.formatShortDate(ev.latestDate)} • ${ev.transactions.length}টি লেনদেন', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(CurrencyFormatter.format(ev.netCost), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: AppColors.expenseRed)),
                  const Text('নিট খরচ', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                ]),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    child: Column(children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text('মোট খরচ: ${CurrencyFormatter.format(ev.totalExpense)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        Text('রিফান্ড: ${CurrencyFormatter.format(ev.totalRefund)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.incomeGreen)),
                        TextButton.icon(
                          onPressed: () => EventActionDialogs.showAddRefund(context, ev.eventName),
                          icon: const Icon(Icons.add_circle_outline, size: 15),
                          label: const Text('রিফান্ড', style: TextStyle(fontSize: 11.5)),
                          style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                        ),
                      ]),
                      const Divider(height: 10),
                      ...ev.transactions.map((t) {
                        final isRef = t.type == TransactionType.reimbursement || t.type == TransactionType.income;
                        return ListTile(
                          dense: true, contentPadding: EdgeInsets.zero,
                          title: Text(t.item ?? t.category ?? 'Item', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          subtitle: Text('${DateFormatter.formatShortDate(t.date)} • ${isRef ? (t.receivedTo ?? '') : t.paidBy}', style: const TextStyle(fontSize: 11)),
                          trailing: Text('${isRef ? '+' : '-'}${CurrencyFormatter.format(t.amount)}', style: TextStyle(fontWeight: FontWeight.bold, color: isRef ? AppColors.incomeGreen : AppColors.expenseRed)),
                        );
                      }),
                    ]),
                  ),
                ],
              ),
            )),
        ],
      ),
    );
  }

  Widget _box(String l, double v, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(color: c.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withOpacity(0.28))),
        child: Column(children: [
          Text(l, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c)),
          const SizedBox(height: 4),
          FittedBox(fit: BoxFit.scaleDown, child: Text(CurrencyFormatter.format(v), style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: c))),
        ]),
      );
}
