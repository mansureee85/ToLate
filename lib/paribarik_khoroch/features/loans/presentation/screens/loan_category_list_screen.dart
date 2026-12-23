import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/loan_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../credit_card/presentation/screens/card_statement_screen.dart';
import '../widgets/bank_loan_summary_card.dart';
import '../widgets/credit_card_loan_bottom_actions.dart';
import '../widgets/loan_item_options_sheet.dart';
import 'add_loan_screen.dart';
import 'loan_repayment_screen.dart';

enum LoanCategoryType { creditCard, bankLoan, personalDebt }

class LoanCategoryListScreen extends StatelessWidget {
  final LoanCategoryType category;
  const LoanCategoryListScreen({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final activeLoans = finance.loans.where((l) => l.isActive && l.remainingAmount > 0).toList();
    final dueCards = finance.creditCards.where((c) => c.totalOutstanding > 0).toList();
    final bankLoans = activeLoans.where((l) => l.loanType.toLowerCase().contains('bank') || l.loanType.toLowerCase().contains('emi')).toList();
    final personalDebts = activeLoans.where((l) => !l.loanType.toLowerCase().contains('bank') && !l.loanType.toLowerCase().contains('emi')).toList();

    final (title, color, total, emptyText, tiles) = switch (category) {
      LoanCategoryType.creditCard => (
          'ক্রেডিট কার্ডের লোন / বকেয়া',
          AppColors.cardIndigo,
          dueCards.fold(0.0, (s, c) => s + c.totalOutstanding),
          'কোনো ক্রেডিট কার্ড বকেয়া নেই।',
          dueCards.map((c) => _itemCard(
                c.name,
                'কেনাকাটা: ${CurrencyFormatter.format(c.purchasesOutstanding)} • ক্যাশ/লোন: ${CurrencyFormatter.format(c.cashAdvanceOutstanding)}',
                c.totalOutstanding,
                Icons.credit_card,
                AppColors.cardIndigo,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => CardStatementScreen(cardId: c.id)),
                ),
              )).toList(),
        ),
      LoanCategoryType.bankLoan => (
          'ব্যাংক লোন (Bank Loans)',
          AppColors.liabilityPurple,
          bankLoans.fold(0.0, (s, l) => s + l.remainingAmount),
          'কোনো বকেয়া ব্যাংক লোন নেই।',
          bankLoans.map((l) {
            final now = DateTime.now();
            TransactionModel? thisMonthTx;
            for (final t in finance.getAllTransactions()) {
              final sameMonth = t.date.year == now.year && t.date.month == now.month;
              final matchesLoan = t.referenceId == l.id ||
                  (t.item?.toLowerCase().contains(l.lender.toLowerCase()) ?? false);
              if (t.type == TransactionType.loanRepayment && sameMonth && matchesLoan) {
                thisMonthTx = t;
                break;
              }
            }
            return BankLoanSummaryCard(
              loan: l,
              currentMonthPayment: thisMonthTx,
              onTap: () => LoanItemOptionsSheet.showForLoan(context, l),
            );
          }).toList(),
        ),
      LoanCategoryType.personalDebt => (
          'ব্যক্তিগত লোন / ধার',
          Colors.deepOrange,
          personalDebts.fold(0.0, (s, l) => s + l.remainingAmount),
          'কোনো ব্যক্তিগত ধার বা লোন নেই।',
          personalDebts.map((l) => _itemCard(
                l.lender,
                '${l.startDate != null ? '${DateFormatter.formatShortDate(l.startDate!)} • ' : ''}${l.notes != null && l.notes!.isNotEmpty ? l.notes! : 'ব্যক্তিগত ধার'}',
                l.remainingAmount,
                Icons.person_outline,
                Colors.deepOrange,
                () => LoanItemOptionsSheet.showForLoan(context, l),
              )).toList(),
        ),
    };

    final initialType = switch (category) {
      LoanCategoryType.creditCard => 'Credit Card Loan',
      LoanCategoryType.bankLoan => 'Bank Loan',
      LoanCategoryType.personalDebt => 'Personal Debt',
    };

    final currentLoans = category == LoanCategoryType.bankLoan ? bankLoans : personalDebts;

    void openRepayment() {
      if (currentLoans.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('পরিশোধ করার মতো কোনো বকেয়া লোন নেই।')),
        );
        return;
      }
      if (currentLoans.length == 1) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => LoanRepaymentScreen(loan: currentLoans.first)));
        return;
      }
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('কোন লোনটি পরিশোধ করবেন?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
                const SizedBox(height: 8),
                ...currentLoans.map((LoanModel l) => ListTile(
                      leading: Icon(Icons.payment, color: color),
                      title: Text(l.lender, style: const TextStyle(fontWeight: FontWeight.w600)),
                      trailing: Text(CurrencyFormatter.format(l.remainingAmount), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.expenseRed)),
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => LoanRepaymentScreen(loan: l)));
                      },
                    )),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Padding(
          padding: const EdgeInsets.only(right: 44),
          child: Text(title, overflow: TextOverflow.ellipsis),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
      ),
      bottomNavigationBar: category == LoanCategoryType.creditCard
          ? CreditCardLoanBottomActions(allCards: finance.creditCards, dueCards: dueCards)
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, -2))],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.incomeGreen,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: openRepayment,
                        icon: const Icon(Icons.payment, size: 17),
                        label: const FittedBox(fit: BoxFit.scaleDown, child: Text('কিস্তি / লোন পরিশোধ', style: TextStyle(fontWeight: FontWeight.bold))),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: color,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddLoanScreen(initialIsMoneyIOwe: true, lockMode: true, initialLoanType: initialType),
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 18),
                        label: const FittedBox(fit: BoxFit.scaleDown, child: Text('নতুন লোন যোগ', style: TextStyle(fontWeight: FontWeight.bold))),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('মোট বকেয়া', style: TextStyle(color: Colors.white70, fontSize: 13)),
              Text(CurrencyFormatter.format(total), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            ]),
          ),
          if (tiles.isEmpty) Center(child: Padding(padding: const EdgeInsets.only(top: 32), child: Text(emptyText, style: const TextStyle(color: AppColors.textSecondary)))) else ...tiles,
        ],
      ),
    );
  }

  Widget _itemCard(String title, String subtitle, double amount, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withOpacity(0.12), child: Icon(icon, color: color, size: 20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(CurrencyFormatter.format(amount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.expenseRed)),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, size: 18, color: AppColors.textSecondary),
        ]),
        onTap: onTap,
      ),
    );
  }
}
