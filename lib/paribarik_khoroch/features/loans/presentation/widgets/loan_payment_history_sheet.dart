import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/loan_model.dart';
import '../../../../shared/models/receivable_model.dart';
import '../../../../shared/models/transaction_model.dart';

class LoanPaymentHistorySheet extends StatelessWidget {
  final String title;
  final DateTime? startDate;
  final double originalAmount;
  final double paidOrReceived;
  final double remainingAmount;
  final bool isReceivable;
  final List<TransactionModel> payments;

  const LoanPaymentHistorySheet({
    super.key,
    required this.title,
    required this.startDate,
    required this.originalAmount,
    required this.paidOrReceived,
    required this.remainingAmount,
    required this.isReceivable,
    required this.payments,
  });

  static void showForLoan(BuildContext context, LoanModel loan) {
    final txs = context.read<FinanceProvider>().getAllTransactions()
        .where((t) => t.referenceId == loan.id && t.type == TransactionType.loanRepayment)
        .toList()..sort((a, b) => b.date.compareTo(a.date));
    _open(context, LoanPaymentHistorySheet(
      title: loan.lender, startDate: loan.startDate, originalAmount: loan.originalAmount,
      paidOrReceived: loan.paidAmount, remainingAmount: loan.remainingAmount, isReceivable: false, payments: txs,
    ));
  }

  static void showForReceivable(BuildContext context, ReceivableModel rec) {
    final txs = context.read<FinanceProvider>().getAllTransactions()
        .where((t) => t.referenceId == rec.id && t.type == TransactionType.loanReceived)
        .toList()..sort((a, b) => b.date.compareTo(a.date));
    _open(context, LoanPaymentHistorySheet(
      title: rec.personName, startDate: rec.date, originalAmount: rec.originalAmount,
      paidOrReceived: rec.receivedAmount, remainingAmount: rec.remainingAmount, isReceivable: true, payments: txs,
    ));
  }

  static void _open(BuildContext context, Widget sheet) {
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => sheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = isReceivable ? const Color(0xFF00796B) : AppColors.liabilityPurple;
    final dateLabel = isReceivable ? 'ধার দেওয়ার তারিখ' : 'ধার নেওয়ার তারিখ';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text('$title — হিস্টোরি', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ]),
            if (startDate != null)
              Text('$dateLabel: ${DateFormatter.formatShortDate(startDate!)}', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('মোট: ${CurrencyFormatter.format(originalAmount)}', style: const TextStyle(fontSize: 12.5)),
              Text('${isReceivable ? 'প্রাপ্ত' : 'পরিশোধিত'}: ${CurrencyFormatter.format(paidOrReceived)}', style: TextStyle(fontSize: 12.5, color: accent, fontWeight: FontWeight.w600)),
              Text('বাকি: ${CurrencyFormatter.format(remainingAmount)}', style: const TextStyle(fontSize: 12.5, color: AppColors.expenseRed, fontWeight: FontWeight.bold)),
            ]),
            const Divider(height: 20),
            if (payments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text('এখনো কোনো পেমেন্টের তারিখ রেকর্ড করা হয়নি।', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: payments.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final tx = payments[i];
                    final sub = tx.note?.isNotEmpty == true ? tx.note! : (tx.receivedTo ?? tx.paidBy);
                    return ListTile(
                      dense: true, contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(radius: 16, backgroundColor: accent.withOpacity(0.12), child: Icon(Icons.event_available, size: 16, color: accent)),
                      title: Text(DateFormatter.formatShortDate(tx.date), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                      subtitle: Text(sub, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      trailing: Text(CurrencyFormatter.format(tx.amount), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: accent)),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
