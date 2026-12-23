import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/models/credit_card_model.dart';
import '../../../../shared/models/transaction_model.dart';
import 'card_reward_charge_dialog.dart';
import 'edit_card_transaction_dialog.dart';

class CardYearlyBenefitSection extends StatefulWidget {
  final CreditCardModel card;
  final List<TransactionModel> cardTransactions;

  const CardYearlyBenefitSection({super.key, required this.card, required this.cardTransactions});

  static bool isRewardTx(TransactionModel t) =>
      t.category == 'Credit Card Reward' || t.paidBy.toLowerCase() == 'reward points';

  static bool isChargeTx(TransactionModel t) => t.category == 'Credit Card Charge';

  @override
  State<CardYearlyBenefitSection> createState() => _CardYearlyBenefitSectionState();
}

class _CardYearlyBenefitSectionState extends State<CardYearlyBenefitSection> {
  String _period = 'FY_CURRENT';

  bool _inPeriod(DateTime d) {
    final now = DateTime.now();
    if (_period == 'ALL') return true;
    if (_period == 'YEAR_CURRENT') return d.year == now.year;
    final fyStartYear = now.month >= 7 ? now.year : now.year - 1;
    final start = DateTime(_period == 'FY_CURRENT' ? fyStartYear : fyStartYear - 1, 7, 1);
    final end = DateTime(start.year + 1, 6, 30, 23, 59, 59);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  void _showHistory(BuildContext context, bool isReward, List<TransactionModel> items) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(isReward ? 'রিওয়ার্ড পয়েন্ট হিস্টোরি' : 'ব্যাংক সার্ভিস চার্জ হিস্টোরি', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold))),
              FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.pop(context);
                  CardRewardChargeDialog.show(context, widget.card, isReward: isReward);
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text('যোগ করুন', style: TextStyle(fontSize: 12)),
              ),
            ]),
            const Divider(),
            if (items.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Center(child: Text('এই সময়কালে কোনো রেকর্ড নেই।', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))))
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final tx = items[i];
                    return ListTile(
                      dense: true, contentPadding: EdgeInsets.zero,
                      title: Text(tx.item ?? (isReward ? 'Reward Points' : 'Service Charge'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      subtitle: Text(DateFormatter.formatShortDate(tx.date), style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(CurrencyFormatter.format(tx.amount), style: TextStyle(fontWeight: FontWeight.bold, color: isReward ? AppColors.incomeGreen : Colors.deepOrange)),
                        IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.edit_outlined, size: 17), onPressed: () { Navigator.pop(context); EditCardTransactionDialog.show(context, tx); }),
                        IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.expenseRed), onPressed: () { Navigator.pop(context); EditCardTransactionDialog.confirmDelete(context, tx); }),
                      ]),
                    );
                  },
                ),
              ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final fyStart = now.month >= 7 ? now.year : now.year - 1;
    final rewards = widget.cardTransactions.where((t) => CardYearlyBenefitSection.isRewardTx(t) && _inPeriod(t.date)).toList();
    final charges = widget.cardTransactions.where((t) => CardYearlyBenefitSection.isChargeTx(t) && _inPeriod(t.date)).toList();
    final rewardSum = rewards.fold(0.0, (s, t) => s + t.amount);
    final chargeSum = charges.fold(0.0, (s, t) => s + t.amount);
    final net = rewardSum - chargeSum;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('রিওয়ার্ড ও ব্যাংক চার্জ (বাৎসরিক)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              value: _period, isDense: true, underline: const SizedBox.shrink(), style: const TextStyle(fontSize: 11.5, color: AppColors.primary, fontWeight: FontWeight.w600),
              items: [
                DropdownMenuItem(value: 'FY_CURRENT', child: Text('অর্থবছর $fyStart-${(fyStart + 1) % 100}')),
                DropdownMenuItem(value: 'FY_PREV', child: Text('অর্থবছর ${fyStart - 1}-${fyStart % 100}')),
                DropdownMenuItem(value: 'YEAR_CURRENT', child: Text('বছর ${now.year}')),
                const DropdownMenuItem(value: 'ALL', child: Text('সব সময়')),
              ],
              onChanged: (v) { if (v != null) setState(() => _period = v); },
            ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _box('রিওয়ার্ড পয়েন্ট', rewardSum, '${rewards.length}টি রেকর্ড', AppColors.incomeGreen, () => _showHistory(context, true, rewards), () => CardRewardChargeDialog.show(context, widget.card, isReward: true))),
            const SizedBox(width: 8),
            Expanded(child: _box('ব্যাংক চার্জ', chargeSum, '${charges.length}টি রেকর্ড', Colors.deepOrange, () => _showHistory(context, false, charges), () => CardRewardChargeDialog.show(context, widget.card, isReward: false))),
          ]),
          const SizedBox(height: 6),
          Text(
            'নিট হিসাব (রিওয়ার্ড − চার্জ): ${net >= 0 ? '+' : ''}${CurrencyFormatter.format(net)}',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: net >= 0 ? AppColors.incomeGreen : AppColors.expenseRed),
          ),
        ]),
      ),
    );
  }

  Widget _box(String title, double amount, String sub, Color color, VoidCallback onTap, VoidCallback onAdd) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withOpacity(0.3))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(child: Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color), overflow: TextOverflow.ellipsis)),
            InkWell(onTap: onAdd, child: Icon(Icons.add_circle, size: 18, color: color)),
          ]),
          const SizedBox(height: 4),
          Text(CurrencyFormatter.format(amount), style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
          Text('$sub • বিস্তারিত', style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
        ]),
      ),
    );
  }
}
