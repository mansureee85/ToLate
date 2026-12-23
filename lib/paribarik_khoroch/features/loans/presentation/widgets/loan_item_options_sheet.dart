import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/credit_card_model.dart';
import '../../../../shared/models/loan_model.dart';
import '../../../credit_card/presentation/screens/card_payment_screen.dart';
import '../../../credit_card/presentation/screens/card_statement_screen.dart';
import '../../../credit_card/presentation/screens/cash_advance_screen.dart';
import '../../../credit_card/presentation/screens/credit_cards_screen.dart';
import '../screens/loan_repayment_screen.dart';
import 'edit_loan_dialog.dart';
import 'loan_payment_history_sheet.dart';

class LoanItemOptionsSheet {
  static void showForCard(BuildContext context, CreditCardModel card) {
    final sub = 'কেনাকাটা: ${CurrencyFormatter.format(card.purchasesOutstanding)} • ক্যাশ/লোন: ${CurrencyFormatter.format(card.cashAdvanceOutstanding)}';
    _open(context, card.name, sub, card.totalOutstanding, [
      _tile(context, Icons.receipt_long, AppColors.primary, 'স্টেটমেন্ট, বিল সাইকেল ও এডিট', () => _push(context, CardStatementScreen(cardId: card.id))),
      _tile(context, Icons.payment, AppColors.incomeGreen, 'বিল / লোন পরিশোধ করুন', () => _push(context, CardPaymentScreen(card: card))),
      _tile(context, Icons.account_balance_wallet, AppColors.cardIndigo, 'ক্যাশ অ্যাডভান্স / কার্ড লোন নিন', () => _push(context, CashAdvanceScreen(card: card))),
      _tile(context, Icons.credit_card, Colors.deepPurple, 'সব ক্রেডিট কার্ড দেখুন', () => _push(context, const CreditCardsScreen())),
    ]);
  }

  static void showForLoan(BuildContext context, LoanModel loan) {
    final datePart = loan.startDate != null ? 'তারিখ: ${DateFormatter.formatShortDate(loan.startDate!)} • ' : '';
    final sub = '$datePart${loan.notes != null && loan.notes!.isNotEmpty ? loan.notes! : 'মোট লোন: ${CurrencyFormatter.format(loan.originalAmount)}'}';
    _open(context, loan.lender, sub, loan.remainingAmount, [
      _tile(context, Icons.payments_outlined, AppColors.incomeGreen, 'টাকা পরিশোধ করুন (Repay)', () => _push(context, LoanRepaymentScreen(loan: loan))),
      _tile(context, Icons.history, Colors.teal, 'পেমেন্ট হিস্টোরি দেখুন (History)', () => LoanPaymentHistorySheet.showForLoan(context, loan)),
      _tile(context, Icons.edit_outlined, AppColors.primary, 'তথ্য এডিট করুন (Edit)', () => EditLoanDialog.show(context, loan)),
      _tile(context, Icons.delete_outline, AppColors.expenseRed, 'ডিলিট করুন (Delete)', () => _confirmDelete(context, loan)),
    ]);
  }

  static void _push(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  static void _open(BuildContext context, String title, String subtitle, double amount, List<Widget> actions) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                Text(CurrencyFormatter.format(amount), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.expenseRed)),
              ]),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const Divider(height: 20),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }

  static Widget _tile(BuildContext context, IconData icon, Color color, String label, VoidCallback onTap) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right, size: 18),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  static Future<void> _confirmDelete(BuildContext context, LoanModel loan) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('লোন ডিলিট করবেন?'),
        content: Text('"${loan.lender}" এর লোনটি স্থায়ীভাবে মুছে ফেলা হবে।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('হ্যাঁ, ডিলিট', style: TextStyle(color: AppColors.expenseRed))),
        ],
      ),
    );
    if (ok == true && context.mounted) await context.read<FinanceProvider>().deleteLoan(loan.id);
  }
}
