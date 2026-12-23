import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/credit_card_model.dart';
import '../../../credit_card/presentation/screens/card_payment_screen.dart';
import '../../../credit_card/presentation/screens/cash_advance_screen.dart';
import '../../../credit_card/presentation/screens/credit_cards_screen.dart';
import 'loan_quick_actions_sheet.dart';

class CreditCardLoanBottomActions extends StatelessWidget {
  final List<CreditCardModel> allCards;
  final List<CreditCardModel> dueCards;

  const CreditCardLoanBottomActions({
    super.key,
    required this.allCards,
    required this.dueCards,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _actionButton(
                      context,
                      icon: Icons.payment,
                      label: 'বিল পরিশোধ',
                      color: AppColors.incomeGreen,
                      onTap: () => _pickCardAndOpen(
                        context,
                        dueCards.isNotEmpty ? dueCards : allCards,
                        'কোন কার্ডের বিল পরিশোধ করবেন?',
                        (card) => CardPaymentScreen(card: card),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _actionButton(
                      context,
                      icon: Icons.account_balance_wallet,
                      label: 'ক্যাশ অ্যাডভান্স',
                      color: AppColors.cardIndigo,
                      onTap: () => _pickCardAndOpen(
                        context,
                        allCards,
                        'কোন কার্ড থেকে ক্যাশ / লোন?',
                        (card) => CashAdvanceScreen(card: card),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CreditCardsScreen()),
                      ),
                      icon: const Icon(Icons.credit_card, size: 17, color: Colors.deepPurple),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('সব ক্রেডিট কার্ড', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.deepPurple)),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.deepPurple.withOpacity(0.35)),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => LoanQuickActionsSheet.showCreditCardFlow(context, context.read<FinanceProvider>()),
                      icon: const Icon(Icons.add, size: 18, color: Colors.white),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('নতুন কার্ড এন্ট্রি', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16, color: Colors.white),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _pickCardAndOpen(
    BuildContext context,
    List<CreditCardModel> cards,
    String title,
    Widget Function(CreditCardModel) pageBuilder,
  ) async {
    if (cards.isEmpty) {
      final created = await CreditCardsScreen.showAddCardDialog(context);
      if (created != null && context.mounted) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => pageBuilder(created)));
      }
      return;
    }
    if (cards.length == 1) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => pageBuilder(cards.first)));
      return;
    }
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              ...cards.map(
                (c) => ListTile(
                  leading: const Icon(Icons.credit_card, color: AppColors.cardIndigo),
                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: Text(
                    CurrencyFormatter.format(c.totalOutstanding),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.expenseRed),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => pageBuilder(c)));
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
