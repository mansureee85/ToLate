import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../loans/presentation/screens/receivables_screen.dart';
import '../../../loans/presentation/screens/total_loan_details_screen.dart';

class QuickSummaryGrid extends StatelessWidget {
  final double officeExpense;
  final double creditCardDue;
  final double loanOutstanding;
  final double pendingReimbursement;
  final double bankLoan;
  final double personalDebt;
  final double receivableTotal;

  const QuickSummaryGrid({
    super.key,
    required this.officeExpense,
    required this.creditCardDue,
    required this.loanOutstanding,
    required this.pendingReimbursement,
    this.bankLoan = 0,
    this.personalDebt = 0,
    this.receivableTotal = 0,
  });

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final now = DateTime.now();
    final repayments = finance.getAllTransactions().where(
          (t) => t.type == TransactionType.loanRepayment || t.type == TransactionType.creditCardPayment,
        );
    final monthRepaid = repayments
        .where((t) => t.date.year == now.year && t.date.month == now.month)
        .fold(0.0, (s, t) => s + t.amount);
    final yearRepaid = repayments
        .where((t) => t.date.year == now.year)
        .fold(0.0, (s, t) => s + t.amount);

    final totalLoan = creditCardDue + loanOutstanding;
    final loanSubtitle = (creditCardDue > 0 || bankLoan > 0 || personalDebt > 0)
        ? 'কার্ড ${CurrencyFormatter.format(creditCardDue)} • ব্যাংক ${CurrencyFormatter.format(bankLoan)} • ধার ${CurrencyFormatter.format(personalDebt)}'
        : 'ক্রেডিট কার্ড + ব্যাংক + ব্যক্তিগত • বিস্তারিত দেখুন';
    final repaidLine = 'এই মাসে শোধ: ${CurrencyFormatter.format(monthRepaid)} • ${now.year}-এ: ${CurrencyFormatter.format(yearRepaid)}';

    return Column(
      children: [
        _buildTile(
          context,
          title: 'Total Loan (মোট লোন)',
          subtitle: loanSubtitle,
          extraLine: repaidLine,
          amount: totalLoan,
          icon: Icons.account_balance_wallet,
          color: AppColors.liabilityPurple,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TotalLoanDetailsScreen())),
        ),
        const SizedBox(height: 10),
        _buildTile(
          context,
          title: 'পাওনা টাকা (Receivables)',
          subtitle: pendingReimbursement > 0
              ? 'ব্যক্তিগত + অফিস পাওনা • বিস্তারিত দেখুন'
              : 'অন্যদের কাছে পাওনা • বিস্তারিত দেখুন',
          amount: receivableTotal,
          icon: Icons.call_received,
          color: AppColors.secondary,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ReceivablesScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    String? extraLine,
    required double amount,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withOpacity(0.35), width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: color.withOpacity(0.12),
                child: Icon(icon, color: color, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                    Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    if (extraLine != null) ...[
                      const SizedBox(height: 2),
                      Text(extraLine, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF065F46))),
                    ],
                  ],
                ),
              ),
              Text(
                CurrencyFormatter.format(amount),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
              ),
              const SizedBox(width: 2),
              Icon(Icons.chevron_right, size: 18, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
