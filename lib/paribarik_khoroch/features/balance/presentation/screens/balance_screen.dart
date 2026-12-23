import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../widgets/wallet_balance_card.dart';
import 'account_ledger_screen.dart';
import 'transfer_screen.dart';

class BalanceScreen extends StatelessWidget {
  const BalanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final accounts = finance.accounts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Balances'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Opening Balances',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.openingBalance),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: AppColors.balanceBlue,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL LIQUID CASH & BANK BALANCE',
                      style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      CurrencyFormatter.format(finance.totalMoneyIHave),
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Bank + My Pocket + Family Cash + bKash + Nagad + Rocket',
                      style: TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.teal,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.withdrawal),
                    icon: const Icon(Icons.atm, size: 18),
                    label: const Text('ATM Withdrawal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.transfer),
                    icon: const Icon(Icons.swap_horiz, size: 18),
                    label: const Text('Transfer'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Individual Accounts & Wallets',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...accounts.map(
              (acc) => WalletBalanceCard(
                account: acc,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AccountLedgerScreen(accountId: acc.id)),
                  );
                },
                onTransfer: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => TransferScreen(initialFrom: acc.displayName)),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            // Section 7.1 notice
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 20, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Need to set initial balances? Configure Opening Balance anytime.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.openingBalance),
                    child: const Text('Setup', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

