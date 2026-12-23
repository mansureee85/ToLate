import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/taka_prefix.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/receivable_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../widgets/loan_list_item.dart';
import '../widgets/edit_loan_dialog.dart';
import '../widgets/receivable_list_item.dart';
import 'loan_repayment_screen.dart';
import 'brac_loan_setup_screen.dart';

class LoansAndDebtsScreen extends StatelessWidget {
  final int initialTabIndex;
  const LoansAndDebtsScreen({super.key, this.initialTabIndex = 0});

  void _showReceiveDialog(BuildContext context, ReceivableModel rec) {
    final amountController = TextEditingController(text: rec.remainingAmount.toStringAsFixed(0));
    final finance = context.read<FinanceProvider>();
    final walletOptions = finance.accounts.map((a) => a.name).toList();
    String receivedTo = walletOptions.isNotEmpty ? walletOptions.first : 'My Pocket (আমার পকেট)';
    DateTime receivedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Receive Repayment: ${rec.personName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Remaining Due: ৳${rec.remainingAmount}', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Received Amount (৳)',
                  prefixIcon: TakaPrefix(),
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: receivedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setDialogState(() => receivedDate = picked);
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Received Date / তারিখ',
                    prefixIcon: Icon(Icons.calendar_today, size: 20),
                    border: OutlineInputBorder(),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DateFormatter.formatShortDate(receivedDate),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const Icon(Icons.arrow_drop_down, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: receivedTo,
                decoration: const InputDecoration(labelText: 'Received To (Wallet)'),
                items: walletOptions
                    .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                    .toList(),
                onChanged: (val) => setDialogState(() => receivedTo = val ?? receivedTo),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
                if (amount > 0) {
                  final finance = context.read<FinanceProvider>();
                  final tx = TransactionModel(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    type: TransactionType.loanReceived,
                    date: receivedDate,
                    amount: amount,
                    paidBy: rec.personName,
                    receivedTo: receivedTo,
                    enteredBy: finance.settings.activeUser,
                    referenceId: rec.id,
                    category: 'Loan Received',
                    item: 'Loan Repayment from ${rec.personName}',
                  );
                  await finance.addTransaction(tx);
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              child: const Text('Record Received'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteLoan(BuildContext context, String loanId, String lender) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Loan/Debt?'),
        content: Text('Are you sure you want to delete the loan "$lender"?\n\nআপনি কি নিশ্চিতভাবে "$lender" ঋণটি মুছে ফেলতে চান?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<FinanceProvider>().deleteLoan(loanId);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Deleted loan: $lender')),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteReceivable(BuildContext context, String recId, String personName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Receivable?'),
        content: Text('Are you sure you want to delete receivable from "$personName"?\n\nআপনি কি নিশ্চিতভাবে "$personName"-এর কাছে পাওনা মুছে ফেলতে চান?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<FinanceProvider>().deleteReceivable(recId);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Deleted receivable: $personName')),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final loans = finance.loans.where((l) => l.isActive).toList();
    final receivables = finance.receivables.where((r) => r.isActive).toList();

    final totalOwed = loans.fold(0.0, (sum, l) => sum + l.remainingAmount);
    final totalReceivable = receivables.fold(0.0, (sum, r) => sum + r.remainingAmount);

    return DefaultTabController(
      length: 2,
      initialIndex: initialTabIndex,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Loans & Debts'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'Money I Owe'),
              Tab(text: 'Others Owe Me'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: AppColors.liabilityPurple,
          child: const Icon(Icons.add, color: Colors.white),
          onPressed: () => Navigator.pushNamed(context, AppRoutes.addLoan),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  color: Colors.white,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Debt / Liabilities:'),
                      Text(
                        CurrencyFormatter.format(totalOwed),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.expenseRed),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: loans.isEmpty
                      ? const EmptyStateView(
                          icon: Icons.account_balance,
                          title: 'No Loans or Debts',
                          message: 'All loans have been settled.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: loans.length,
                          itemBuilder: (context, index) {
                            final loan = loans[index];
                            return LoanListItem(
                              loan: loan,
                              onRepay: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => LoanRepaymentScreen(loan: loan)),
                                );
                              },
                              onConfigure: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => BracLoanSetupScreen(loan: loan)),
                                );
                              },
                              onEdit: () => EditLoanDialog.show(context, loan),
                              onDelete: () => _confirmDeleteLoan(context, loan.id, loan.lender),
                            );
                          },
                        ),
                ),
              ],
            ),
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  color: Colors.white,
                  child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Receivables:'),
                    Text(
                      CurrencyFormatter.format(totalReceivable),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.secondary),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: receivables.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.handshake,
                        title: 'No Active Receivables',
                        message: 'You have no money pending from others.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: receivables.length,
                        itemBuilder: (context, index) {
                          final rec = receivables[index];
                          return ReceivableListItem(
                            receivable: rec,
                            onReceive: () => _showReceiveDialog(context, rec),
                            onDelete: () => _confirmDeleteReceivable(context, rec.id, rec.personName),
                          );
                        },
                      ),
              ),
            ],
            ),
          ],
        ),
      ),
    );
  }
}
