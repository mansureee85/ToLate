import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/reimbursement_status.dart';
import '../../../../shared/enums/transaction_type.dart';

class OfficeReimbursementScreen extends StatelessWidget {
  const OfficeReimbursementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final allOffice = finance
        .getAllTransactions()
        .where((t) => t.isReimbursable)
        .toList();

    final pendingList = allOffice.where((t) => t.reimbursementStatus != ReimbursementStatus.settled).toList();
    final reimbursementsReceived = finance
        .getAllTransactions()
        .where((t) => t.type == TransactionType.reimbursement)
        .toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Office Reimbursements'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pending Claims'),
              Tab(text: 'Received / History'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            pendingList.isEmpty
                ? const EmptyStateView(
                    icon: Icons.check_circle_outline,
                    title: 'No Pending Reimbursements',
                    message: 'All office claims have been fully reimbursed.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: pendingList.length,
                    itemBuilder: (context, index) {
                      final item = pendingList[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          title: Text(item.item ?? item.subcategory ?? 'Office Expense', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            'Paid by: ${item.paidBy} • Date: ${DateFormatter.formatShortDate(item.date)}\nTotal: ${CurrencyFormatter.format(item.amount)} | Reimbursed: ${CurrencyFormatter.format(item.reimbursedAmount)}',
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.format(item.pendingReimbursementAmount),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.expenseRed),
                              ),
                              Text(
                                item.reimbursementStatus?.displayName ?? 'Pending',
                                style: TextStyle(fontSize: 11, color: Colors.amber.shade900),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            reimbursementsReceived.isEmpty
                ? const EmptyStateView(
                    icon: Icons.history,
                    title: 'No Reimbursement Records',
                    message: 'Received office settlements will appear here.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: reimbursementsReceived.length,
                    itemBuilder: (context, index) {
                      final item = reimbursementsReceived[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFE0F2FE),
                            child: Icon(Icons.arrow_downward, color: AppColors.secondary, size: 20),
                          ),
                          title: Text(item.item ?? 'Reimbursement Settlement'),
                          subtitle: Text('Received to: ${item.receivedTo} • ${DateFormatter.formatShortDate(item.date)}'),
                          trailing: Text(
                            CurrencyFormatter.format(item.amount),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.incomeGreen),
                          ),
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}
