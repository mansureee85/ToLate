import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/validators/financial_validator.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../shared/controllers/finance_provider.dart';

class OpeningBalanceScreen extends StatelessWidget {
  const OpeningBalanceScreen({super.key});

  void _editOpeningBalance(BuildContext context, {
    required String targetId,
    required String targetType,
    required String name,
    required double currentOpening,
  }) async {
    final controller = TextEditingController(text: currentOpening > 0 ? currentOpening.toStringAsFixed(0) : '');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Opening Balance: $name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Section 7.1 Rule: Opening Balance sets the starting baseline. Changing it will record an audit trail log.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: controller,
              label: 'Opening Amount (৳)',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: FinancialValidator.validateAmount,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save Baseline'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final double? newAmt = double.tryParse(controller.text.trim());
      if (newAmt != null && newAmt >= 0) {
        final finance = context.read<FinanceProvider>();
        await finance.setOpeningBalance(
          targetId: targetId,
          targetType: targetType,
          amount: newAmt,
          performedBy: finance.settings.activeUser,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Updated opening balance for $name to ৳$newAmt')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Opening Balance Baseline (7.1)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: const Row(
              children: [
                Icon(Icons.info, color: AppColors.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Set opening balances on initial setup or account creation. Opening balance is NOT counted as monthly income or expense.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Accounts & Wallets', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 6),
          ...finance.accounts.map((a) => Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  title: Text(a.displayName),
                  subtitle: Text('Opening Balance: ${CurrencyFormatter.format(a.openingBalance)}'),
                  trailing: TextButton(
                    onPressed: () => _editOpeningBalance(
                      context,
                      targetId: a.id,
                      targetType: 'account',
                      name: a.displayName,
                      currentOpening: a.openingBalance,
                    ),
                    child: const Text('Set / Edit'),
                  ),
                ),
              )),
          const SizedBox(height: 16),
          const Text('Credit Cards (Opening Outstanding)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 6),
          ...finance.creditCards.map((c) => Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  title: Text(c.name),
                  subtitle: Text('Opening Outstanding: ${CurrencyFormatter.format(c.openingOutstanding)}'),
                  trailing: TextButton(
                    onPressed: () => _editOpeningBalance(
                      context,
                      targetId: c.id,
                      targetType: 'creditCard',
                      name: c.name,
                      currentOpening: c.openingOutstanding,
                    ),
                    child: const Text('Set / Edit'),
                  ),
                ),
              )),
          const SizedBox(height: 16),
          const Text('Loans & Debts (Opening Amount)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 6),
          ...finance.loans.map((l) => Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  title: Text(l.lender),
                  subtitle: Text('Opening Balance: ${CurrencyFormatter.format(l.openingBalance)}'),
                  trailing: TextButton(
                    onPressed: () => _editOpeningBalance(
                      context,
                      targetId: l.id,
                      targetType: 'loan',
                      name: l.lender,
                      currentOpening: l.openingBalance,
                    ),
                    child: const Text('Set / Edit'),
                  ),
                ),
              )),
          const SizedBox(height: 16),
          const Text('Receivables (Opening Amount)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 6),
          ...finance.receivables.map((r) => Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  title: Text(r.personName),
                  subtitle: Text('Opening Amount: ${CurrencyFormatter.format(r.openingBalance)}'),
                  trailing: TextButton(
                    onPressed: () => _editOpeningBalance(
                      context,
                      targetId: r.id,
                      targetType: 'receivable',
                      name: r.personName,
                      currentOpening: r.openingBalance,
                    ),
                    child: const Text('Set / Edit'),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
