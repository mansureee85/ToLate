import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../credit_card/presentation/screens/card_payment_screen.dart';
import '../../../expense/presentation/screens/expense_entry_screen.dart';
import '../../../loans/presentation/screens/loan_repayment_screen.dart';

class _BillItem {
  final String title;
  final bool isPaid;
  final String statusText;
  final VoidCallback onTap;
  const _BillItem({required this.title, required this.isPaid, required this.statusText, required this.onTap});
}

class MonthlyBillsChecklistCard extends StatefulWidget {
  final FinanceProvider finance;
  const MonthlyBillsChecklistCard({super.key, required this.finance});

  @override
  State<MonthlyBillsChecklistCard> createState() => _MonthlyBillsChecklistCardState();
}

class _MonthlyBillsChecklistCardState extends State<MonthlyBillsChecklistCard> {
  bool _expanded = false;

  bool _hasTx(List<TransactionModel> txs, List<String> keywords) {
    for (final t in txs) {
      if (t.type != TransactionType.expense && t.type != TransactionType.creditCardPurchase) continue;
      final hay = '${t.category ?? ''} ${t.subcategory ?? ''} ${t.item ?? ''} ${t.note ?? ''}'.toLowerCase();
      if (keywords.any(hay.contains)) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.finance;
    final monthKey = f.currentMonthKey;
    final monthTxs = f.getTransactions(monthKey: monthKey);

    final items = <_BillItem>[
      _BillItem(
        title: 'বাসা ভাড়া (Home Rent)',
        isPaid: _hasTx(monthTxs, ['home rent', 'বাসা ভাড়া', 'বাড়ি ভাড়া', 'ভাড়া']),
        statusText: 'প্রতি মাসের বিল',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpenseEntryScreen(initialCategory: 'Home Rent', initialItem: 'বাসা ভাড়া'))),
      ),
      _BillItem(
        title: 'ইন্টারনেট / WiFi বিল',
        isPaid: _hasTx(monthTxs, ['internet', 'wifi', 'ইন্টারনেট', 'ওয়াইফাই', 'ব্রডব্যান্ড']),
        statusText: 'মাসিক বিল',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpenseEntryScreen(initialCategory: 'Bills', initialItem: 'Internet / WiFi Bill'))),
      ),
      _BillItem(
        title: 'বিদ্যুৎ / গ্যাস বিল',
        isPaid: _hasTx(monthTxs, ['electricity', 'gas', 'বিদ্যুৎ', 'কারেন্ট', 'গ্যাস']),
        statusText: 'ইউটিলিটি বিল',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpenseEntryScreen(initialCategory: 'Bills', initialItem: 'Electricity / Gas Bill'))),
      ),
      _BillItem(
        title: 'স্কুল ফি (School Fee)',
        isPaid: _hasTx(monthTxs, ['school fee', 'স্কুল ফি', 'টিউশন', 'বেতন']),
        statusText: 'সামিয়া ও সারিয়া',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpenseEntryScreen(initialCategory: 'Education', initialItem: 'School Fee'))),
      ),
      ...f.loans.where((l) => l.isActive && l.hasInstallmentSchedule && l.remainingAmount > 0).map((loan) {
        final paid = monthTxs.any((t) =>
            t.type == TransactionType.loanRepayment &&
            (t.referenceId == loan.id || (t.item?.toLowerCase().contains(loan.lender.toLowerCase()) ?? false)));
        return _BillItem(
          title: '${loan.lender} কিস্তি',
          isPaid: paid,
          statusText: '৳${loan.monthlyInstallment.toStringAsFixed(0)}',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LoanRepaymentScreen(loan: loan))),
        );
      }),
      ...f.creditCards.where((c) => c.totalOutstanding > 0).map((card) {
        final paid = monthTxs.any((t) =>
            t.type == TransactionType.creditCardPayment &&
            (t.referenceId == card.id || (t.receivedTo?.toLowerCase() == card.name.toLowerCase())));
        return _BillItem(
          title: '${card.name} বিল',
          isPaid: paid,
          statusText: 'বকেয়া ৳${card.totalOutstanding.toStringAsFixed(0)}',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CardPaymentScreen(card: card))),
        );
      }),
    ];

    final doneCount = items.where((i) => i.isPaid).length;
    final pendingCount = items.length - doneCount;

    return Card(
      margin: const EdgeInsets.only(top: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: pendingCount > 0 ? Colors.amber.shade300 : Colors.green.shade200),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: (pendingCount > 0 ? Colors.amber.shade100 : Colors.green.shade100),
                    child: Icon(
                      pendingCount > 0 ? Icons.checklist_rtl : Icons.task_alt,
                      size: 19,
                      color: pendingCount > 0 ? Colors.amber.shade900 : AppColors.incomeGreen,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'মাসিক বিল চেকলিস্ট (${DateFormatter.formatMonthYear(f.selectedDate)})',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          pendingCount == 0
                              ? 'সব বিল পরিশোধিত ($doneCount/${items.length})'
                              : '$doneCountটি দেওয়া হয়েছে • $pendingCountটি এখনো বাকি',
                          style: TextStyle(fontSize: 11.5, color: pendingCount > 0 ? Colors.orange.shade800 : AppColors.incomeGreen, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  Icon(_expanded ? Icons.expand_less : Icons.expand_more, color: Colors.grey.shade600),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1),
            ...items.map((it) => ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  leading: Icon(
                    it.isPaid ? Icons.check_circle : Icons.schedule,
                    size: 19,
                    color: it.isPaid ? AppColors.incomeGreen : Colors.orange.shade700,
                  ),
                  title: Text(it.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: Text(it.statusText, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  trailing: it.isPaid
                      ? const Text('দেওয়া হয়েছে', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.incomeGreen))
                      : TextButton(
                          onPressed: it.onTap,
                          style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                          child: const Text('দিন', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                  onTap: it.isPaid ? null : it.onTap,
                )),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}
