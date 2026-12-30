import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../widgets/loan_quick_actions_sheet.dart';
import '../widgets/total_loan_section_card.dart';
import 'loan_category_list_screen.dart';
import 'loan_repayment_report_screen.dart';

class TotalLoanDetailsScreen extends StatelessWidget {
  const TotalLoanDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final activeLoans = finance.loans.where((l) => l.isActive && l.remainingAmount > 0).toList();
    final bankLoans = activeLoans.where((l) => l.loanType.toLowerCase().contains('bank') || l.loanType.toLowerCase().contains('emi')).toList();
    final personalDebts = activeLoans.where((l) => !l.loanType.toLowerCase().contains('bank') && !l.loanType.toLowerCase().contains('emi')).toList();
    final dueCards = finance.creditCards.where((c) => c.totalOutstanding > 0).toList();

    final cardTotal = dueCards.fold(0.0, (s, c) => s + c.totalOutstanding);
    final bankTotal = bankLoans.fold(0.0, (s, l) => s + l.remainingAmount);
    final personalTotal = personalDebts.fold(0.0, (s, l) => s + l.remainingAmount);
    final grandTotal = cardTotal + bankTotal + personalTotal;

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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Total Loan (মোট লোনের বিস্তারিত)'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.liabilityPurple,
        onPressed: () => LoanQuickActionsSheet.showMainMenu(context),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.liabilityPurple,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TOTAL LOAN & DEBT (মোট দেনা)', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 6),
                Text(
                  CurrencyFormatter.format(grandTotal),
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'ক্রেডিট কার্ড + ব্যাংক লোন + ব্যক্তিগত লোন',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          // Monthly & Yearly Loan Repayment Report Card
          TotalLoanCategoryCard(
            title: 'লোন পরিশোধ রিপোর্ট (মাসিক ও বাৎসরিক)',
            subtitle: 'এই মাসে শোধ: ${CurrencyFormatter.format(monthRepaid)} • ${now.year} সালে মোট শোধ',
            icon: Icons.bar_chart_rounded,
            color: const Color(0xFF065F46),
            amount: yearRepaid,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoanRepaymentReportScreen()),
            ),
          ),
          TotalLoanCategoryCard(
            title: 'ক্রেডিট কার্ডের লোন / বকেয়া',
            subtitle: dueCards.isEmpty ? 'কোনো বকেয়া কার্ড নেই' : '${dueCards.length}টি কার্ড • বিস্তারিত দেখতে ট্যাপ করুন',
            icon: Icons.credit_card,
            color: AppColors.cardIndigo,
            amount: cardTotal,
            onTap: () => _openCategory(context, LoanCategoryType.creditCard),
          ),
          TotalLoanCategoryCard(
            title: 'ব্যাংক লোন (Bank Loans)',
            subtitle: bankLoans.isEmpty ? 'কোনো ব্যাংক লোন নেই' : '${bankLoans.length}টি ব্যাংক লোন • বিস্তারিত দেখতে ট্যাপ করুন',
            icon: Icons.account_balance,
            color: AppColors.liabilityPurple,
            amount: bankTotal,
            onTap: () => _openCategory(context, LoanCategoryType.bankLoan),
          ),
          TotalLoanCategoryCard(
            title: 'ব্যক্তিগত লোন / ধার (Personal Debts)',
            subtitle: personalDebts.isEmpty ? 'কোনো ব্যক্তিগত ধার নেই' : '${personalDebts.length}টি ব্যক্তিগত ধার • বিস্তারিত দেখতে ট্যাপ করুন',
            icon: Icons.people_outline,
            color: Colors.deepOrange,
            amount: personalTotal,
            onTap: () => _openCategory(context, LoanCategoryType.personalDebt),
          ),
        ],
      ),
    );
  }

  void _openCategory(BuildContext context, LoanCategoryType category) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LoanCategoryListScreen(category: category)),
    );
  }
}
