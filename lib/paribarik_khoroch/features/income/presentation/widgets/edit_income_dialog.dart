import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/transaction_model.dart';

class EditIncomeDialog extends StatefulWidget {
  final TransactionModel transaction;

  const EditIncomeDialog({super.key, required this.transaction});

  static Future<void> show(BuildContext context, TransactionModel tx) {
    return showDialog(
      context: context,
      builder: (_) => EditIncomeDialog(transaction: tx),
    );
  }

  @override
  State<EditIncomeDialog> createState() => _EditIncomeDialogState();
}

class _EditIncomeDialogState extends State<EditIncomeDialog> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  late String _source;
  late String _account;

  static const _sources = ['Salary', 'Bonus', 'TDA', 'Tiffin Bill', 'Other'];

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(text: widget.transaction.amount.toStringAsFixed(0));
    _noteCtrl = TextEditingController(text: widget.transaction.note ?? '');
    _source = widget.transaction.category ?? 'Salary';
    _account = widget.transaction.receivedTo ?? widget.transaction.paidBy;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) return;

    final updated = widget.transaction.copyWith(
      amount: amount,
      category: _source,
      item: _source,
      paidBy: _account,
      receivedTo: _account,
      note: _noteCtrl.text.trim(),
    );
    await context.read<FinanceProvider>().updateTransaction(updated);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.read<FinanceProvider>();
    final accounts = {...finance.accounts.map((a) => a.name), _account}.toList();
    final sources = {..._sources, _source}.toList();

    return AlertDialog(
      title: const Text('ইনকাম এডিট করুন (Edit Income)', style: TextStyle(fontSize: 16)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: _source,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Income Type'),
              items: sources.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() => _source = v ?? _source),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (৳)', prefixText: '৳ '),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _account,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Received To (Account)'),
              items: accounts.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
              onChanged: (v) => setState(() => _account = v ?? _account),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(labelText: 'Note (Optional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.incomeGreen),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
