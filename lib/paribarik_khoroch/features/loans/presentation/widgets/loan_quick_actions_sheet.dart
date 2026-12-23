import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/credit_card_model.dart';
import '../../../../shared/models/loan_model.dart';
import '../../../credit_card/presentation/screens/card_payment_screen.dart';
import '../../../credit_card/presentation/screens/cash_advance_screen.dart';
import '../../../credit_card/presentation/screens/credit_cards_screen.dart';
import '../../../expense/presentation/screens/expense_entry_screen.dart';
import '../screens/add_loan_screen.dart';
import '../screens/loan_repayment_screen.dart';

class LoanQuickActionsSheet {
  /// Top-level `+` menu on Total Loan page: Credit Card / Bank Loan / Personal Debt
  static void showMainMenu(BuildContext context) {
    final finance = context.read<FinanceProvider>();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('কোন ধরনের লোন / এন্ট্রি করবেন?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
              const SizedBox(height: 10),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFE8EAF6), child: Icon(Icons.credit_card, color: AppColors.cardIndigo, size: 20)),
                title: const Text('ক্রেডিট কার্ড (Credit Card)', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('খরচ, ক্যাশ অ্যাডভান্স, বিল পরিশোধ, ধার', style: TextStyle(fontSize: 11.5)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(ctx);
                  showCreditCardFlow(context, finance);
                },
              ),
              ListTile(
                leading: CircleAvatar(backgroundColor: AppColors.liabilityPurple.withOpacity(0.12), child: const Icon(Icons.account_balance, color: AppColors.liabilityPurple, size: 20)),
                title: const Text('ব্যাংক লোন (Bank Loan)', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('নতুন ব্যাংক লোন বা কিস্তি পরিশোধ', style: TextStyle(fontSize: 11.5)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(ctx);
                  showLoanSubMenu(context, finance, isBankLoan: true);
                },
              ),
              ListTile(
                leading: CircleAvatar(backgroundColor: Colors.deepOrange.withOpacity(0.12), child: const Icon(Icons.people_outline, color: Colors.deepOrange, size: 20)),
                title: const Text('ব্যক্তিগত লোন / ধার (Personal Debt)', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('নতুন ব্যক্তিগত ধার বা শোধ করা', style: TextStyle(fontSize: 11.5)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(ctx);
                  showLoanSubMenu(context, finance, isBankLoan: false);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Pick card (or add first card if none exist) then show card actions
  static Future<void> showCreditCardFlow(BuildContext context, FinanceProvider finance) async {
    final cards = finance.creditCards;
    if (cards.isEmpty) {
      final created = await CreditCardsScreen.showAddCardDialog(context);
      if (created != null && context.mounted) {
        showCardActions(context, created);
      }
      return;
    }
    if (cards.length == 1) {
      showCardActions(context, cards.first);
      return;
    }
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('কোন ক্রেডিট কার্ড বেছে নেবেন?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
              const SizedBox(height: 10),
              ...cards.map((c) => ListTile(
                    leading: const CircleAvatar(backgroundColor: Color(0xFFE8EAF6), child: Icon(Icons.credit_card, color: AppColors.cardIndigo, size: 20)),
                    title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: Text(CurrencyFormatter.format(c.totalOutstanding), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.expenseRed)),
                    onTap: () {
                      Navigator.pop(ctx);
                      showCardActions(context, c);
                    },
                  )),
            ],
          ),
        ),
      ),
    );
  }

  /// Exact 4 actions for a specific Credit Card (shared by CardStatementScreen & Loan pages)
  static void showCardActions(BuildContext context, CreditCardModel card) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${card.name} — নতুন এন্ট্রি', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
              const SizedBox(height: 10),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFFFEBEE), child: Icon(Icons.shopping_bag_outlined, color: AppColors.expenseRed, size: 20)),
                title: const Text('কার্ড দিয়ে কেনাকাটা / খরচ', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => ExpenseEntryScreen(initialPaidBy: card.name)));
                },
              ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFE8EAF6), child: Icon(Icons.account_balance_wallet_outlined, color: AppColors.cardIndigo, size: 20)),
                title: const Text('ক্যাশ অ্যাডভান্স / কার্ড লোন নেওয়া', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => CashAdvanceScreen(card: card)));
                },
              ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFE8F5E9), child: Icon(Icons.payment, color: AppColors.incomeGreen, size: 20)),
                title: const Text('কার্ডের বিল পরিশোধ করা', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => CardPaymentScreen(card: card)));
                },
              ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFE0F2F1), child: Icon(Icons.send_outlined, color: Colors.teal, size: 20)),
                title: const Text('কার্ড থেকে কাউকে ধার / টাকা দেওয়া', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AddLoanScreen(
                        initialIsMoneyIOwe: false,
                        lockMode: true,
                        initialAccountOption: card.name,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sub-menu for Bank Loan or Personal Debt: Add New OR Pay Installment/Repay
  static void showLoanSubMenu(BuildContext context, FinanceProvider finance, {required bool isBankLoan}) {
    final activeLoans = finance.loans.where((l) => l.isActive && l.remainingAmount > 0).toList();
    final filtered = activeLoans.where((l) {
      final isBank = l.loanType.toLowerCase().contains('bank') || l.loanType.toLowerCase().contains('emi');
      return isBankLoan ? isBank : !isBank;
    }).toList();
    final color = isBankLoan ? AppColors.liabilityPurple : Colors.deepOrange;
    final loanType = isBankLoan ? 'Bank Loan' : 'Personal Debt';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(isBankLoan ? 'ব্যাংক লোন এন্ট্রি' : 'ব্যক্তিগত লোন / ধার এন্ট্রি', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
              const SizedBox(height: 10),
              ListTile(
                leading: CircleAvatar(backgroundColor: color.withOpacity(0.12), child: Icon(Icons.add, color: color, size: 20)),
                title: Text(isBankLoan ? 'নতুন ব্যাংক লোন যোগ করুন' : 'নতুন ব্যক্তিগত ধার যোগ করুন', style: const TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AddLoanScreen(initialIsMoneyIOwe: true, lockMode: true, initialLoanType: loanType),
                    ),
                  );
                },
              ),
              if (filtered.isNotEmpty)
                ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFFE8F5E9), child: Icon(Icons.payment, color: AppColors.incomeGreen, size: 20)),
                  title: Text(isBankLoan ? 'ব্যাংক লোনের কিস্তি পরিশোধ' : 'ব্যক্তিগত ধার পরিশোধ', style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickLoanToPay(context, filtered, color);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  static void _pickLoanToPay(BuildContext context, List<LoanModel> loans, Color color) {
    if (loans.length == 1) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => LoanRepaymentScreen(loan: loans.first)));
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
              ...loans.map((l) => ListTile(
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
}
