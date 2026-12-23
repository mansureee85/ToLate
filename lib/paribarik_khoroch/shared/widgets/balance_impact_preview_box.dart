import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../controllers/finance_provider.dart';

class BalanceImpactPreviewBox extends StatelessWidget {
  final FinanceProvider finance;
  final String sourceName;
  final double amount;
  final bool isIncoming;
  final String? transferToName;
  final bool skipIfNoImpact;

  const BalanceImpactPreviewBox({
    super.key,
    required this.finance,
    required this.sourceName,
    required this.amount,
    this.isIncoming = false,
    this.transferToName,
    this.skipIfNoImpact = true,
  });

  static ({String label, double before, double after, bool isCard})? compute({
    required FinanceProvider finance,
    required String name,
    required double delta,
  }) {
    final lower = name.trim().toLowerCase();
    if (lower.isEmpty ||
        lower.contains('আগে নেওয়া') ||
        lower.contains('বাসার স্টক') ||
        lower.contains('টাকা কাটবে না') ||
        lower == 'prior payment' ||
        lower == 'reward points') {
      return null;
    }
    final accIdx = finance.accounts.indexWhere(
      (a) => a.name.toLowerCase() == lower || a.id == name || (a.customName?.toLowerCase() == lower),
    );
    if (accIdx != -1) {
      final acc = finance.accounts[accIdx];
      return (label: acc.displayName, before: acc.currentBalance, after: acc.currentBalance + delta, isCard: false);
    }
    final cardIdx = finance.creditCards.indexWhere(
      (c) => c.name.toLowerCase() == lower || c.id == name,
    );
    if (cardIdx != -1) {
      final card = finance.creditCards[cardIdx];
      final after = (card.totalOutstanding - delta).clamp(0.0, double.infinity);
      return (label: '${card.name} বকেয়া', before: card.totalOutstanding, after: after, isCard: true);
    }
    return null;
  }

  static String formatImpactLine(FinanceProvider finance, String name, double delta) {
    final info = compute(finance: finance, name: name, delta: delta);
    if (info == null) return '';
    return '${info.label}: ${CurrencyFormatter.format(info.before)} ➔ ${CurrencyFormatter.format(info.after)}';
  }

  @override
  Widget build(BuildContext context) {
    if (amount <= 0) return const SizedBox.shrink();
    final primaryDelta = isIncoming ? amount : -amount;
    final primary = compute(finance: finance, name: sourceName, delta: primaryDelta);
    final secondary = transferToName != null
        ? compute(finance: finance, name: transferToName!, delta: amount)
        : null;
    if (primary == null && secondary == null) return const SizedBox.shrink();

    final color = isIncoming ? AppColors.incomeGreen : (primary?.isCard == true ? AppColors.cardIndigo : AppColors.primary);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.account_balance_wallet_outlined, size: 15, color: color),
            const SizedBox(width: 6),
            Text('ব্যালেন্স পরিবর্তন (আগে ➔ পরে)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
          ]),
          if (primary != null) _line(primary.label, primary.before, primary.after, primary.isCard ? AppColors.expenseRed : (primary.after >= primary.before ? AppColors.incomeGreen : AppColors.expenseRed)),
          if (secondary != null) _line(secondary.label, secondary.before, secondary.after, AppColors.incomeGreen),
        ],
      ),
    );
  }

  Widget _line(String label, double before, double after, Color afterColor) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 8),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(CurrencyFormatter.format(before), style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
              const Text('  ➔  ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              Text(CurrencyFormatter.format(after), style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: afterColor)),
            ]),
          ],
        ),
      );
}
