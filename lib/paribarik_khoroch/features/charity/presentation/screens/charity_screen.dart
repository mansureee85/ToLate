import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../domain/charity_calculator.dart';
import '../widgets/add_charity_dialog.dart';

class CharityScreen extends StatelessWidget {
  const CharityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final summary = CharityCalculator.calculate(finance.getAllTransactions());

    return Scaffold(
      appBar: AppBar(title: const Text('দান ও সাদাকা (Charity)')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF00796B),
        onPressed: () => AddCharityDialog.show(context),
        icon: const Icon(Icons.volunteer_activism, color: Colors.white),
        label: const Text('দান যোগ করুন', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 80),
        children: [
          Row(children: [
            Expanded(child: _statBox('আজকের দান', summary.todayTotal, Colors.teal)),
            const SizedBox(width: 8),
            Expanded(child: _statBox('এই মাসে', summary.monthTotal, const Color(0xFF2E7D32))),
            const SizedBox(width: 8),
            Expanded(child: _statBox('এই বছরে', summary.yearTotal, Colors.indigo)),
          ]),
          if (summary.byPurpose.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('খাতভিত্তিক দান (মোট)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: summary.byPurpose.entries.map((e) => Chip(
                      backgroundColor: Colors.teal.withOpacity(0.08),
                      side: BorderSide(color: Colors.teal.withOpacity(0.25)),
                      visualDensity: VisualDensity.compact,
                      label: Text('${e.key}: ${CurrencyFormatter.format(e.value)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF00695C))),
                    )).toList(),
                  ),
                ]),
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Text('দানের তালিকা (হিস্টোরি)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (summary.transactions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(child: Text('এখনো কোনো দান রেকর্ড করা হয়নি।\nনিচের বাটন বা ভয়েস দিয়ে যোগ করুন।', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary))),
            )
          else
            ...summary.transactions.map((tx) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(backgroundColor: Colors.teal.withOpacity(0.12), child: const Icon(Icons.volunteer_activism, color: Color(0xFF00796B), size: 18)),
                title: Text(tx.item ?? tx.subcategory ?? 'দান', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                subtitle: Text('${DateFormatter.formatShortDate(tx.date)} • ${tx.paidBy}${tx.note != null && tx.note!.isNotEmpty ? ' • ${tx.note}' : ''}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(
                    tx.amount > 0
                        ? CurrencyFormatter.format(tx.amount)
                        : (tx.quantity != null
                            ? '${tx.quantity == tx.quantity!.roundToDouble() ? tx.quantity!.toStringAsFixed(0) : tx.quantity} ${tx.unit ?? ''}'.trim()
                            : CurrencyFormatter.format(0)),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF00796B)),
                  ),
                  IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.edit_outlined, size: 17, color: AppColors.primary), onPressed: () => AddCharityDialog.show(context, existing: tx)),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.expenseRed),
                    onPressed: () => finance.deleteTransaction(tx.id),
                  ),
                ]),
              ),
            )),
        ],
      ),
    );
  }

  Widget _statBox(String label, double amount, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.28))),
        child: Column(children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          const SizedBox(height: 6),
          FittedBox(fit: BoxFit.scaleDown, child: Text(CurrencyFormatter.format(amount), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color))),
        ]),
      );
}
