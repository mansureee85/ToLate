import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/validators/financial_validator.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';

class TransferScreen extends StatefulWidget {
  final String? initialFrom;
  const TransferScreen({super.key, this.initialFrom});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  late String _fromAccount;
  String _toAccount = AppConstants.accountSarminMoney;

  @override
  void initState() {
    super.initState();
    _fromAccount = widget.initialFrom ?? AppConstants.accountMansurPocket;
    if (_fromAccount == _toAccount) {
      _toAccount = AppConstants.accountPubaliBank;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveTransfer() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fromAccount == _toAccount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('উৎস ও গন্তব্য অ্যাকাউন্ট আলাদা হতে হবে!')),
      );
      return;
    }

    final finance = context.read<FinanceProvider>();
    final amount = double.parse(_amountController.text.trim());

    await finance.addTransaction(TransactionModel(
      id: const Uuid().v4(),
      type: TransactionType.transfer,
      date: _selectedDate,
      amount: amount,
      paidBy: _fromAccount,
      receivedTo: _toAccount,
      enteredBy: finance.settings.activeUser,
      category: 'Transfer',
      item: 'Transfer: $_fromAccount → $_toAccount',
      note: _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : null,
    ));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ ট্রান্সফার সেভ হয়েছে!'), backgroundColor: Colors.teal),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final allAccounts = <String>{
      ...finance.accounts.map((a) => a.name),
      AppConstants.accountMansurPocket,
      AppConstants.accountPubaliBank,
      AppConstants.accountSarminMoney,
      AppConstants.accountBkash,
      AppConstants.accountNagad,
      AppConstants.accountRocket,
    }.toList();
    if (!allAccounts.contains(_fromAccount)) _fromAccount = allAccounts.first;
    if (!allAccounts.contains(_toAccount)) _toAccount = allAccounts.last;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(title: const Text('অ্যাকাউন্ট ট্রান্সফার (Transfer)')),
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
                        labelText: 'Amount (ট্রান্সফারের পরিমাণ ৳) *',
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
                      value: _fromAccount,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'কোন অ্যাকাউন্ট থেকে (From)', border: OutlineInputBorder()),
                      items: allAccounts.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (v) { if (v != null) setState(() => _fromAccount = v); },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _toAccount,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'কোন অ্যাকাউন্টে যাবে (To)', border: OutlineInputBorder()),
                      items: allAccounts.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (v) { if (v != null) setState(() => _toAccount = v); },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _noteController,
                      decoration: const InputDecoration(labelText: 'নোট (Note — ঐচ্ছিক)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _amountController,
                      builder: (_, val, _) => BalanceImpactPreviewBox(
                        finance: finance,
                        sourceName: _fromAccount,
                        amount: double.tryParse(val.text.trim()) ?? 0,
                        transferToName: _toAccount,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saveTransfer,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('ট্রান্সফার সেভ করুন (Save Transfer)', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.teal,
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
