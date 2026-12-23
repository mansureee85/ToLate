import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/enums/reimbursement_status.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../expense/presentation/screens/expense_entry_screen.dart';
import '../widgets/office_3d_box_card.dart';
import '../widgets/office_expense_summary_card.dart';
import '../widgets/office_expense_list_item.dart';
import 'office_home_screen.dart';

class OfficeExpenseScreen extends StatefulWidget {
  const OfficeExpenseScreen({super.key});

  @override
  State<OfficeExpenseScreen> createState() => _OfficeExpenseScreenState();
}

class _OfficeExpenseScreenState extends State<OfficeExpenseScreen> {
  int _filterIndex = 0; // 0 = All, 1 = Pending, 2 = Settled

  void _showSettlementDialog(BuildContext context, TransactionModel tx) {
    final amountController = TextEditingController(text: tx.pendingReimbursementAmount.toStringAsFixed(2));
    final finance = context.read<FinanceProvider>();
    final walletOptions = finance.accounts.map((a) => a.name).toList();
    String destinationAccount = walletOptions.isNotEmpty ? walletOptions.first : 'My Pocket (আমার পকেট)';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Office Reimbursement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Item: ${tx.item ?? tx.subcategory}'),
            Text('Total Expense: ৳${tx.amount}'),
            Text('Pending: ৳${tx.pendingReimbursementAmount}'),
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Reimbursed Amount (৳)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: destinationAccount,
              decoration: const InputDecoration(labelText: 'Received To'),
              items: walletOptions
                  .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                  .toList(),
              onChanged: (val) => destinationAccount = val ?? destinationAccount,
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
                final reimbTx = TransactionModel(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  type: TransactionType.reimbursement,
                  date: DateTime.now(),
                  amount: amount,
                  paidBy: 'Office Reimbursement',
                  receivedTo: destinationAccount,
                  enteredBy: finance.settings.activeUser,
                  referenceId: tx.id,
                  category: 'Office Reimbursement',
                  item: 'Reimbursement for ${tx.item ?? tx.subcategory}',
                );
                await finance.addTransaction(reimbTx);
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Receive Reimbursement'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final officeExpenses = finance
        .getAllTransactions()
        .where((t) =>
            t.isReimbursable &&
            (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final pendingList = officeExpenses.where((t) => t.reimbursementStatus != ReimbursementStatus.settled && t.pendingReimbursementAmount > 0).toList();
    final settledList = officeExpenses.where((t) => t.reimbursementStatus == ReimbursementStatus.settled || t.pendingReimbursementAmount <= 0).toList();
    final visibleList = _filterIndex == 1 ? pendingList : (_filterIndex == 2 ? settledList : officeExpenses);

    final totalExpense = officeExpenses.fold(0.0, (sum, t) => sum + t.amount);
    final reimbursable = officeExpenses.where((t) => t.isReimbursable).fold(0.0, (sum, t) => sum + t.amount);
    final reimbursed = officeExpenses.where((t) => t.isReimbursable).fold(0.0, (sum, t) => sum + t.reimbursedAmount);
    final pending = officeExpenses
        .where((t) => t.isReimbursable && t.reimbursementStatus != ReimbursementStatus.settled)
        .fold(0.0, (sum, t) => sum + t.pendingReimbursementAmount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Office Expenses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.dashboard_customize_outlined),
            tooltip: 'Office Overview & Meal System',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OfficeHomeScreen()),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.officeReimbursement),
            child: const Text('Reimbursements', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.indigo,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ExpenseEntryScreen(
              initialForWhom: 'Office',
              initialCategory: 'Office',
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: OfficeExpenseSummaryCard(
              totalExpense: totalExpense,
              reimbursable: reimbursable,
              reimbursed: reimbursed,
              pending: pending,
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(
              children: [
                _chip(0, 'সব (${officeExpenses.length})'),
                const SizedBox(width: 6),
                _chip(1, 'বাকি (${pendingList.length})'),
                const SizedBox(width: 6),
                _chip(2, 'ফেরত পেয়েছি (${settledList.length})'),
              ],
            ),
          ),
          Expanded(
            child: visibleList.isEmpty
                ? EmptyStateView(
                    icon: Icons.business,
                    title: 'কোনো অফিস খরচ নেই',
                    message: 'অফিসের কাজের সব বাজার ও খরচ এখানে সংরক্ষিত থাকবে।',
                    buttonLabel: 'Add Office Expense',
                    onButtonPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ExpenseEntryScreen(initialForWhom: 'Office', initialCategory: 'Office')),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 84),
                    itemCount: visibleList.length,
                    itemBuilder: (context, index) {
                      final item = visibleList[index];
                      return OfficeExpenseListItem(
                        transaction: item,
                        onTap: () => Office3dBoxCard.showDetailSheet(context, item, finance),
                        onReimburse: item.isReimbursable && item.reimbursementStatus != ReimbursementStatus.settled
                            ? () => _showSettlementDialog(context, item)
                            : null,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chip(int idx, String label) {
    final active = _filterIndex == idx;
    return Expanded(
      child: ChoiceChip(
        label: FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? Colors.white : Colors.indigo))),
        selected: active,
        selectedColor: Colors.indigo,
        onSelected: (_) => setState(() => _filterIndex = idx),
      ),
    );
  }
}
