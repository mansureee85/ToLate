import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../loans/presentation/widgets/loan_quick_actions_sheet.dart';
import '../../domain/card_billing_cycle_calculator.dart';
import '../widgets/card_yearly_benefit_section.dart';
import '../widgets/edit_card_transaction_dialog.dart';
import 'credit_cards_screen.dart';

class CardStatementScreen extends StatelessWidget {
  final String cardId;
  const CardStatementScreen({super.key, required this.cardId});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final card = finance.creditCards.firstWhere((c) => c.id == cardId, orElse: () => finance.creditCards.first);
    final summary = CardBillingCycleCalculator.calculate(card: card, allTransactions: finance.getAllTransactions());

    return Scaffold(
      appBar: AppBar(title: Text(card.name)),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, -2))],
          ),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.cardIndigo,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
            ),
            onPressed: () => LoanQuickActionsSheet.showCardActions(context, card),
            icon: const Icon(Icons.add),
            label: const Text('নতুন এন্ট্রি (খরচ / লোন / বিল / ধার)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Row(children: [
            Expanded(child: _cycleBox('চলতি বিল (Current Due)', summary.currentBilledDue, 'শেষ তারিখ: ${DateFormatter.formatShortDate(summary.currentDueDate)}', AppColors.expenseRed)),
            const SizedBox(width: 10),
            Expanded(child: _cycleBox('পরের বিল (Next Cycle)', summary.nextCycleUnbilled, 'শেষ তারিখ: ${DateFormatter.formatShortDate(summary.nextDueDate)}', Colors.teal.shade700)),
          ]),
          const SizedBox(height: 10),
          // Limit + Used + Available Limit Card (for both BRAC & Meghna)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.indigo.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.indigo.shade100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'স্টেটমেন্ট তারিখ: প্রতি মাসের ${card.statementDay} তারিখ',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.cardIndigo),
                    ),
                    InkWell(
                      onTap: () => CreditCardsScreen.showEditCardDialog(context, card),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit, size: 13, color: AppColors.cardIndigo),
                          SizedBox(width: 3),
                          Text('কার্ড এডিট', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.cardIndigo)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _limitStat('মোট লিমিট', card.creditLimit, AppColors.cardIndigo)),
                    Expanded(child: _limitStat('মোট বকেয়া', card.totalOutstanding, AppColors.expenseRed)),
                    Expanded(child: _limitStat('বাকি লিমিট', card.availableLimit, AppColors.incomeGreen)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CardYearlyBenefitSection(card: card, cardTransactions: summary.cardTransactions),
          if (summary.unrecordedBalance > 0)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                dense: true,
                leading: const CircleAvatar(backgroundColor: Color(0xFFFFF3E0), child: Icon(Icons.history, color: Colors.deepOrange, size: 18)),
                title: const Text('আগের বকেয়া (Opening / Unrecorded)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                subtitle: Text('চলতি বিলে যুক্ত • স্টেটমেন্টের আগের বকেয়া', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                trailing: Text(CurrencyFormatter.format(summary.unrecordedBalance), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.expenseRed)),
              ),
            ),
          const Text('কার্ডের সব লেনদেন (তারিখ ও এডিট):', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (summary.cardTransactions.isEmpty)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('এই কার্ডে কোনো লেনদেন নেই।', style: TextStyle(color: AppColors.textSecondary))))
          else
            ...summary.cardTransactions.map((tx) {
              final isPay = tx.type == TransactionType.creditCardPayment;
              final isReward = CardYearlyBenefitSection.isRewardTx(tx);
              final isCharge = CardYearlyBenefitSection.isChargeTx(tx);
              final isCash = tx.type == TransactionType.creditCardCashAdvance;
              final isBilled = summary.isBilledDate(tx.date);
              final badgeText = isReward ? 'রিওয়ার্ড' : (isCharge ? 'ব্যাংক চার্জ' : (isPay ? 'পরিশোধ' : (isBilled ? 'চলতি বিল' : 'পরের বিল')));
              final badgeColor = isReward ? Colors.teal : (isCharge ? Colors.deepOrange : (isPay ? AppColors.incomeGreen : (isBilled ? AppColors.expenseRed : Colors.teal)));

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Line 1: Full item name + amount (nothing overlaps!)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              tx.item ?? tx.category ?? 'Card Tx',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            CurrencyFormatter.format(tx.amount),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: isPay ? AppColors.incomeGreen : AppColors.expenseRed,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Line 2: Date • Type + Cycle Badge + Edit/Delete
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '${DateFormatter.formatShortDate(tx.date)} • ${isPay ? 'বিল পরিশোধ' : (isCash ? 'ক্যাশ লোন' : 'কেনাকাটা')}',
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(color: badgeColor.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
                                  child: Text(badgeText, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: badgeColor)),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                            onPressed: () => EditCardTransactionDialog.show(context, tx),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.expenseRed),
                            onPressed: () => EditCardTransactionDialog.confirmDelete(context, tx),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _limitStat(String label, double val, Color color) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(CurrencyFormatter.format(val), style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
          ),
        ],
      );

  Widget _cycleBox(String title, double amount, String dueLabel, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4), width: 1.2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 6),
        Text(CurrencyFormatter.format(amount), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(dueLabel, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
      ]),
    );
  }
}
