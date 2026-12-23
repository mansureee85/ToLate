import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../widgets/office_3d_box_card.dart';

class OfficeExpense3dBoardScreen extends StatelessWidget {
  const OfficeExpense3dBoardScreen({super.key});

  static const List<List<Color>> _palettes = [
    [Color(0xFF00897B), Color(0xFF004D40)],
    [Color(0xFF3949AB), Color(0xFF1A237E)],
    [Color(0xFFFB8C00), Color(0xFFE65100)],
    [Color(0xFF8E24AA), Color(0xFF4A148C)],
    [Color(0xFF039BE5), Color(0xFF01579B)],
    [Color(0xFFE53935), Color(0xFFB71C1C)],
  ];

  IconData _iconFor(TransactionModel tx) {
    final c = '${tx.category ?? ''} ${tx.item ?? ''}'.toLowerCase();
    if (c.contains('transport') || c.contains('train') || c.contains('bus') || c.contains('ট্রেন') || c.contains('ভাড়া')) return Icons.train;
    if (c.contains('fuel') || c.contains('bike') || c.contains('তেল')) return Icons.local_gas_station;
    if (c.contains('meal') || c.contains('food') || c.contains('bazar') || c.contains('খাবার')) return Icons.restaurant;
    if (c.contains('tea') || c.contains('snack') || c.contains('চা')) return Icons.coffee;
    if (tx.isReimbursable) return Icons.assignment_return;
    return Icons.business_center;
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final monthLabel = DateFormatter.formatMonthYear(finance.selectedDate);
    final officeTxs = finance
        .getTransactions()
        .where((t) =>
            (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) &&
            (t.forWhom == 'Office' || t.isReimbursable || (t.category?.toLowerCase().contains('office') ?? false)))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(
        title: const Text('অফিস খরচ (Office Expense)'),
        actions: [
          IconButton(
            tooltip: 'Office Hub',
            icon: const Icon(Icons.dashboard_customize_outlined),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.officeHome),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF00695C), Color(0xFF00897B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: const Color(0xFF00695C).withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 6))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Office Expense — $monthLabel', style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(CurrencyFormatter.format(finance.thisMonthOfficeExpense), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('ফেরতযোগ্য: ${CurrencyFormatter.format(finance.thisMonthOfficeReimbursableExpense)}', style: const TextStyle(color: Colors.white, fontSize: 11.5)),
                Text('মিল/বাজার: ${CurrencyFormatter.format(finance.thisMonthOfficeMealExpense)}', style: const TextStyle(color: Colors.white, fontSize: 11.5)),
                Text('ব্যক্তিগত: ${CurrencyFormatter.format(finance.thisMonthOfficePersonalExpense)}', style: const TextStyle(color: Colors.white, fontSize: 11.5)),
              ]),
            ]),
          ),
          const SizedBox(height: 18),
          Text('অফিস খরচের আইটেমসমূহ (${officeTxs.length}টি)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 12),
          if (officeTxs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text('এই মাসে এখনো কোনো অফিস খরচ নেই।', style: TextStyle(color: Colors.grey))),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.05,
              ),
              itemCount: officeTxs.length,
              itemBuilder: (ctx, i) {
                final tx = officeTxs[i];
                return Office3dBoxCard(
                  title: tx.item ?? tx.category ?? 'Office Expense',
                  subtitle: '${DateFormatter.formatShortDate(tx.date)} • ${tx.paidBy}',
                  amount: tx.amount,
                  icon: _iconFor(tx),
                  gradient: _palettes[i % _palettes.length],
                  onTap: () => Office3dBoxCard.showDetailSheet(context, tx, finance),
                );
              },
            ),
        ],
      ),
    );
  }
}
