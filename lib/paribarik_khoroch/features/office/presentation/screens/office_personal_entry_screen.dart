import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';

class OfficePersonalEntryScreen extends StatefulWidget {
  const OfficePersonalEntryScreen({super.key});

  @override
  State<OfficePersonalEntryScreen> createState() => _OfficePersonalEntryScreenState();
}

class _OfficePersonalEntryScreenState extends State<OfficePersonalEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _itemController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String _selectedPaidBy = AppConstants.accountMansurPocket;

  @override
  void dispose() {
    _itemController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    final finance = context.read<FinanceProvider>();
    final amount = double.parse(_amountController.text.trim());

    // Save as standard expense under Office with category 'Office Personal', isReimbursable = false
    final tx = TransactionModel(
      id: 'office_pers_${DateTime.now().millisecondsSinceEpoch}',
      type: TransactionType.expense,
      date: _selectedDate,
      amount: amount,
      paidBy: _selectedPaidBy,
      enteredBy: finance.settings.activeUser,
      forWhom: 'Office',
      category: 'Office Personal',
      subcategory: 'Snacks/Tea',
      item: _itemController.text.trim(),
      note: _noteController.text.trim(),
      isReimbursable: false,
    );

    await finance.addTransaction(tx);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Text('Add Office Personal Expense'),
        backgroundColor: Colors.white,
        foregroundColor: BrandColors.textPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Date picker
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => _selectedDate = picked);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  child: Text(DateFormat('dd MMMM yyyy').format(_selectedDate)),
                ),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _itemController,
                decoration: const InputDecoration(
                  labelText: 'Item (Biscuits / Tea / Snacks / Coffee) *',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter item name' : null,
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount (৳) *',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (v) => (v == null || double.tryParse(v) == null || double.parse(v) <= 0)
                    ? 'Enter valid amount'
                    : null,
              ),
              const SizedBox(height: 14),

              DropdownButtonFormField<String>(
                initialValue: _selectedPaidBy,
                decoration: const InputDecoration(
                  labelText: 'Paid By (Account/Card used)',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: const [
                  DropdownMenuItem(value: AppConstants.accountMansurPocket, child: Text(AppConstants.accountMansurPocket)),
                  DropdownMenuItem(value: AppConstants.accountPubaliBank, child: Text(AppConstants.accountPubaliBank)),
                  DropdownMenuItem(value: 'Other', child: Text('Other')),
                ],
                onChanged: (val) => setState(() => _selectedPaidBy = val ?? AppConstants.accountMansurPocket),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (Optional)',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: BrandColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Save Personal Office Expense', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

