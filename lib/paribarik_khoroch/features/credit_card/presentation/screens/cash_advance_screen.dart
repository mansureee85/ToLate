import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/validators/financial_validator.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/credit_card_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';

class CashAdvanceScreen extends StatefulWidget {
  final CreditCardModel card;
  const CashAdvanceScreen({super.key, required this.card});

  @override
  State<CashAdvanceScreen> createState() => _CashAdvanceScreenState();
}

class _CashAdvanceScreenState extends State<CashAdvanceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String _receivedTo = AppConstants.accountMansurPocket;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveCashAdvance() async {
    if (!_formKey.currentState!.validate()) return;
    final finance = context.read<FinanceProvider>();
    final amount = double.parse(_amountController.text.trim());

    await finance.addTransaction(TransactionModel(
      id: const Uuid().v4(),
      type: TransactionType.creditCardCashAdvance,
      date: _selectedDate,
      amount: amount,
      paidBy: widget.card.name,
      receivedTo: _receivedTo,
      enteredBy: finance.settings.activeUser,
      referenceId: widget.card.id,
      category: 'Credit Card Cash Advance',
      item: '${widget.card.name} Cash Advance',
      note: _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : null,
    ));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ ${widget.card.name} থেকে ৳${amount.toStringAsFixed(0)} ক্যাশ অ্যাডভান্স সেভ হয়েছে!'),
          backgroundColor: AppColors.cardIndigo,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final wallets = <String>{
      ...finance.accounts.map((a) => a.name),
      AppConstants.accountMansurPocket,
      AppConstants.accountPubaliBank,
      AppConstants.accountBkash,
      AppConstants.accountNagad,
      AppConstants.accountRocket,
      AppConstants.accountSarminMoney,
    }.toList();
    if (!wallets.contains(_receivedTo)) _receivedTo = wallets.first;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(title: Text('ক্যাশ অ্যাডভান্স: ${widget.card.name}')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              elevation: 2,
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      decoration: const InputDecoration(
                        labelText: 'ক্যাশ / লোনের পরিমাণ (৳) *',
                        prefixText: '৳ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: FinancialValidator.validateAmount,
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: () async {
                        final p = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (p != null) setState(() => _selectedDate = p);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'তারিখ (Date)',
                          prefixIcon: Icon(Icons.calendar_today, size: 18),
                          border: OutlineInputBorder(),
                        ),
                        child: Text(DateFormatter.formatShortDate(_selectedDate), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _receivedTo,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'কোন অ্যাকাউন্টে টাকা ঢুকবে (Received To)',
                        border: OutlineInputBorder(),
                      ),
                      items: wallets.map((w) => DropdownMenuItem(value: w, child: Text(w, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (v) { if (v != null) setState(() => _receivedTo = v); },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _noteController,
                      decoration: const InputDecoration(
                        labelText: 'কী বাবদ / নোট (ঐচ্ছিক)',
                        prefixIcon: Icon(Icons.notes, size: 18),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _amountController,
                      builder: (_, val, _) => BalanceImpactPreviewBox(
                        finance: finance,
                        sourceName: widget.card.name,
                        amount: double.tryParse(val.text.trim()) ?? 0,
                        transferToName: _receivedTo,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saveCashAdvance,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('ক্যাশ অ্যাডভান্স সেভ করুন', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.cardIndigo,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
