import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/amount_card.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../expense/presentation/screens/expense_hub_screen.dart';

class PrimaryFinancialCards extends StatelessWidget {
  final double income;
  final double prevIncome;
  final double balance;
  final double expense;
  final double prevExpense;

  const PrimaryFinancialCards({
    super.key,
    required this.income,
    required this.prevIncome,
    required this.balance,
    required this.expense,
    required this.prevExpense,
  });

  String _calcDiff(double current, double prev) {
    if (prev <= 0) return 'Current';
    final diff = current - prev;
    final pct = (diff / prev * 100).abs().toStringAsFixed(1);
    if (diff > 0) return '↑ $pct% vs last month';
    if (diff < 0) return '↓ $pct% vs last month';
    return '= Same as last month';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AmountCard(
          title: 'CURRENT BALANCE',
          amount: balance,
          color: AppColors.balanceBlue,
          icon: Icons.account_balance_wallet,
          subtitle: 'Bank + Mansur Pocket + Sarmin',
          onTap: () => Navigator.pushNamed(context, AppRoutes.balance),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AmountCard(
                title: 'INCOME',
                amount: income,
                color: AppColors.incomeGreen,
                icon: Icons.trending_up,
                subtitle: _calcDiff(income, prevIncome),
                onTap: () => Navigator.pushNamed(context, AppRoutes.income),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AmountCard(
                title: 'EXPENSE',
                amount: expense,
                color: AppColors.expenseRed,
                icon: Icons.trending_down,
                subtitle: _calcDiff(expense, prevExpense),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ExpenseHubScreen()),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

