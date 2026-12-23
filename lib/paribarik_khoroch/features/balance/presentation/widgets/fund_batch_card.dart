import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../domain/account_ledger_calculator.dart';

class FundBatchCard extends StatelessWidget {
  final FundBatchSummary batch;
  final bool initiallyExpanded;

  const FundBatchCard({super.key, required this.batch, this.initiallyExpanded = false});

  String _typeTag(TransactionType t) => switch (t) {
        TransactionType.transfer || TransactionType.withdrawal => 'ট্রান্সফার / ATM',
        TransactionType.loanRepayment => 'লোন কিস্তি',
        TransactionType.creditCardPayment => 'কার্ড বিল',
        TransactionType.loanGiven => 'ধার দেওয়া',
        _ => 'খরচ',
      };

  @override
  Widget build(BuildContext context) {
    final isDone = batch.initialAmount > 0 && batch.remainingAmount <= 0.5;
    final progress = batch.initialAmount > 0 ? (batch.spentAmount / batch.initialAmount).clamp(0.0, 1.0) : 1.0;
    final accent = isDone ? Colors.blueGrey : AppColors.balanceBlue;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: accent.withOpacity(0.28))),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        title: Row(children: [
          Expanded(child: Text(batch.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5), overflow: TextOverflow.ellipsis)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(color: (isDone ? Colors.grey : AppColors.incomeGreen).withOpacity(0.14), borderRadius: BorderRadius.circular(10)),
            child: Text(isDone ? 'শেষ' : 'চলমান', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: isDone ? Colors.grey.shade700 : AppColors.incomeGreen)),
          ),
        ]),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(batch.date != null ? 'জমা: ${DateFormatter.formatShortDate(batch.date!)}' : 'পূর্বের জের', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              Text('মোট: ${CurrencyFormatter.format(batch.initialAmount)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: progress, minHeight: 6, backgroundColor: Colors.grey.shade200, color: isDone ? Colors.blueGrey : AppColors.expenseRed),
            ),
            const SizedBox(height: 4),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('খরচ/ট্রান্সফার: ${CurrencyFormatter.format(batch.spentAmount)}', style: const TextStyle(fontSize: 11, color: AppColors.expenseRed, fontWeight: FontWeight.w600)),
              Text('বাকি: ${CurrencyFormatter.format(batch.remainingAmount)}', style: const TextStyle(fontSize: 11.5, color: AppColors.incomeGreen, fontWeight: FontWeight.bold)),
            ]),
          ]),
        ),
        children: [
          if (batch.allocations.isEmpty)
            const Padding(padding: EdgeInsets.fromLTRB(14, 0, 14, 12), child: Text('এই জমার টাকা এখনো খরচ হয়নি।', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)))
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Column(children: [
                const Divider(height: 8),
                ...batch.allocations.map((a) {
                  final tx = a.transaction;
                  final label = (tx.item != null && tx.item!.isNotEmpty) ? tx.item! : (tx.category ?? 'লেনদেন');
                  final dest = (tx.receivedTo != null && tx.receivedTo!.isNotEmpty) ? ' → ${tx.receivedTo}' : '';
                  return ListTile(
                    dense: true, contentPadding: EdgeInsets.zero, visualDensity: VisualDensity.compact,
                    title: Text('$label$dest', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      '${DateFormatter.formatShortDate(tx.date)} • ${_typeTag(tx.type)}${a.isPartialSplit ? ' (আংশিক)' : ''}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    trailing: Text('-${CurrencyFormatter.format(a.allocatedAmount)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.expenseRed)),
                  );
                }),
              ]),
            ),
        ],
      ),
    );
  }
}
