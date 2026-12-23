import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../models/parsed_receipt_item.dart';

class ReceiptReviewScreen extends StatefulWidget {
  final String merchant;
  final DateTime date;
  final List<ParsedReceiptItem> items;

  const ReceiptReviewScreen({
    super.key,
    required this.merchant,
    required this.date,
    required this.items,
  });

  @override
  State<ReceiptReviewScreen> createState() => _ReceiptReviewScreenState();
}

class _ReceiptReviewScreenState extends State<ReceiptReviewScreen> {
  late List<ParsedReceiptItem> _items;
  String _paidBy = AppConstants.accountMansurPocket;

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.items);
  }

  double get _totalAmount => _items.fold(0.0, (s, i) => s + i.total);

  void _confirmAndSave() async {
    final finance = context.read<FinanceProvider>();
    final isCard = _paidBy.contains('Credit Card');

    for (final item in _items) {
      final tx = TransactionModel(
        id: const Uuid().v4(),
        type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
        date: widget.date,
        amount: item.total,
        paidBy: _paidBy,
        enteredBy: finance.settings.activeUser,
        forWhom: item.forWhom,
        category: item.category,
        item: item.item,
        quantity: item.quantity,
        unit: item.unit,
        unitPrice: item.unitPrice,
        note: 'AI Receipt: ${widget.merchant}',
      );
      await finance.addTransaction(tx);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Successfully confirmed and saved ${_items.length} items to ledger!')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review Scanned Receipt (AI)')),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            color: Colors.amber.shade50,
            child: Row(
              children: [
                Icon(Icons.shield_outlined, color: Colors.amber.shade900),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Section 41 Rule: AI never silently saves records. Review, edit and confirm before saving.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.merchant, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('Extracted ${_items.length} items', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
                Text(
                  CurrencyFormatter.format(_totalAmount),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.expenseRed),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: DropdownButtonFormField<String>(
              initialValue: _paidBy,
              decoration: const InputDecoration(labelText: 'Paid By'),
              items: const [
                DropdownMenuItem(value: AppConstants.accountMansurPocket, child: Text(AppConstants.accountMansurPocket)),
                DropdownMenuItem(value: AppConstants.accountPubaliBank, child: Text(AppConstants.accountPubaliBank)),
                DropdownMenuItem(value: 'Sarmin', child: Text('Sarmin')),
                DropdownMenuItem(value: AppConstants.cardBrac, child: Text(AppConstants.cardBrac)),
                DropdownMenuItem(value: AppConstants.cardMeghna, child: Text(AppConstants.cardMeghna)),
              ],
              onChanged: (val) => setState(() => _paidBy = val ?? AppConstants.accountMansurPocket),
            ),
          ),
          const SizedBox(height: 8),
          const Divider(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final it = _items[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(it.item, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            Text(CurrencyFormatter.format(it.total), style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${it.quantity} ${it.unit} × ৳${it.unitPrice} • ${it.category} • For: ${it.forWhom}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: () {
                                // Simple in-dialog editor for item
                                final editController = TextEditingController(text: it.item);
                                final amtController = TextEditingController(text: it.total.toStringAsFixed(0));
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Edit Item'),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        TextField(controller: editController, decoration: const InputDecoration(labelText: 'Item Name')),
                                        const SizedBox(height: 8),
                                        TextField(controller: amtController, decoration: const InputDecoration(labelText: 'Amount (৳)')),
                                      ],
                                    ),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                                      FilledButton(
                                        onPressed: () {
                                          setState(() {
                                            it.item = editController.text.trim();
                                            it.total = double.tryParse(amtController.text.trim()) ?? it.total;
                                          });
                                          Navigator.pop(ctx);
                                        },
                                        child: const Text('Save'),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              icon: const Icon(Icons.edit, size: 14),
                              label: const Text('Edit', style: TextStyle(fontSize: 11)),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                              onPressed: () => setState(() => _items.removeAt(index)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.incomeGreen,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _confirmAndSave,
              icon: const Icon(Icons.check),
              label: Text('Confirm & Save ${_items.length} Items to Ledger'),
            ),
          ),
        ],
      ),
    );
  }
}

