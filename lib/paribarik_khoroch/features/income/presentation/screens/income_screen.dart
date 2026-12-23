import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../app/routes/app_routes.dart';
import '../widgets/income_list_item.dart';
import '../widgets/edit_income_dialog.dart';

class IncomeScreen extends StatelessWidget {
  const IncomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final incomes = finance.getTransactions(type: TransactionType.income);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Income Overview'),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.incomeGreen,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addIncome),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16.0),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormatter.formatMonthYear(finance.selectedDate),
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Total: ${CurrencyFormatter.format(finance.thisMonthIncome)}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.incomeGreen,
                      ),
                    ),
                  ],
                ),
                FilledButton.tonalIcon(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.addIncome),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Income'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: incomes.isEmpty
                ? EmptyStateView(
                    icon: Icons.trending_up,
                    title: 'No Income Entries',
                    message: 'Record your salary, bonus, or other income for this month.',
                    buttonLabel: 'Add Income',
                    onButtonPressed: () => Navigator.pushNamed(context, AppRoutes.addIncome),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: incomes.length,
                    itemBuilder: (context, index) {
                      final item = incomes[index];
                      return IncomeListItem(
                        transaction: item,
                        onEdit: () => EditIncomeDialog.show(context, item),
                        onDelete: () => finance.deleteTransaction(item.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

