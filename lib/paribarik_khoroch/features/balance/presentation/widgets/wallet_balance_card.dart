import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/models/account_model.dart';

class WalletBalanceCard extends StatelessWidget {
  final AccountModel account;
  final VoidCallback onTransfer;
  final VoidCallback? onTap;

  const WalletBalanceCard({
    super.key,
    required this.account,
    required this.onTransfer,
    this.onTap,
  });

  (Color, IconData) get _style {
    final l = account.id.toLowerCase();
    if (l == 'bkash' || account.name.toLowerCase().contains('bkash')) return (const Color(0xFFE2136E), Icons.phone_android);
    if (l == 'nagad' || account.name.toLowerCase().contains('nagad')) return (const Color(0xFFF6921E), Icons.phone_android);
    if (l == 'rocket' || account.name.toLowerCase().contains('rocket')) return (const Color(0xFF8C3494), Icons.rocket_launch);
    if (l == 'pubali_bank') return (AppColors.primary, Icons.account_balance);
    return (AppColors.balanceBlue, Icons.account_balance_wallet);
  }

  @override
  Widget build(BuildContext context) {
    final (accent, icon) = _style;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: accent.withOpacity(0.12),
          child: Icon(icon, color: accent, size: 20),
        ),
        title: Text(account.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(
          'Opening: ${CurrencyFormatter.format(account.openingBalance)} • বিস্তারিত দেখুন',
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              CurrencyFormatter.format(account.currentBalance),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: account.currentBalance >= 0 ? AppColors.balanceBlue : AppColors.expenseRed,
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.swap_horiz, color: AppColors.primary),
              tooltip: 'Transfer from this account',
              onPressed: onTransfer,
            ),
          ],
        ),
      ),
    );
  }
}

