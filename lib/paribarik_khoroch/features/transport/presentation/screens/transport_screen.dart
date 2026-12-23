import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../widgets/transport_list_item.dart';

class TransportScreen extends StatelessWidget {
  const TransportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final transportExpenses = finance
        .getTransactions()
        .where((t) => t.category == 'Transport')
        .toList();

    final totalTransport = transportExpenses.fold(0.0, (sum, t) => sum + t.amount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transport Expenses'),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addTransport),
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
                      'Total: ${CurrencyFormatter.format(totalTransport)}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                  ],
                ),
                FilledButton.tonalIcon(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.addTransport),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Fare'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: transportExpenses.isEmpty
                ? EmptyStateView(
                    icon: Icons.directions_bus,
                    title: 'No Transport Records',
                    message: 'Record your daily train, van, bus or auto commutes.',
                    buttonLabel: 'Add Transport Fare',
                    onButtonPressed: () => Navigator.pushNamed(context, AppRoutes.addTransport),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: transportExpenses.length,
                    itemBuilder: (context, index) {
                      final item = transportExpenses[index];
                      return TransportListItem(
                        transaction: item,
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

