import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';
import '../../../ai/voice/voice_quantity_parser.dart';

class OfficeMealBazarEntryScreen extends StatefulWidget {
  const OfficeMealBazarEntryScreen({super.key});

  @override
  State<OfficeMealBazarEntryScreen> createState() => _OfficeMealBazarEntryScreenState();
}

class _OfficeMealBazarEntryScreenState extends State<OfficeMealBazarEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _itemController = TextEditingController();
  final _quantityController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String _selectedUnit = 'kg';
  String _selectedPaidBy = AppConstants.accountMansurPocket;

  @override
  void dispose() {
    _itemController.dispose();
    _quantityController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final finance = context.read<FinanceProvider>();
    final amount = double.parse(_amountController.text.trim());
    final qty = double.tryParse(_quantityController.text.trim());

    await finance.addTransaction(TransactionModel(
      id: 'meal_bazar_${DateTime.now().millisecondsSinceEpoch}',
      type: _selectedPaidBy.toLowerCase().contains('card')
          ? TransactionType.creditCardPurchase
          : TransactionType.expense,
      date: _selectedDate,
      amount: amount,
      paidBy: _selectedPaidBy,
      enteredBy: finance.settings.activeUser,
      forWhom: 'Office',
      category: 'Office Meal',
      subcategory: 'Meal Bazar',
      item: _itemController.text.trim().isNotEmpty ? 'অফিস মিল বাজার — ${_itemController.text.trim()}' : 'অফিস মিল বাজার',
      quantity: (qty != null && qty > 0) ? qty : null,
      unit: (qty != null && qty > 0) ? _selectedUnit : null,
      note: _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : null,
      isReimbursable: false,
    ));

    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final accounts = <String>{
      ...finance.accounts.map((a) => a.name),
      ...finance.creditCards.map((c) => c.name),
      AppConstants.accountMansurPocket,
      AppConstants.accountPubaliBank,
      AppConstants.accountBkash,
      AppConstants.accountNagad,
      AppConstants.accountRocket,
    }.toList();
    if (!accounts.contains(_selectedPaidBy)) _selectedPaidBy = accounts.first;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Padding(
          padding: EdgeInsets.only(right: 44),
          child: Text('অফিস মিল বাজার (Meal Bazar)', overflow: TextOverflow.ellipsis),
        ),
      ),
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
                        labelText: 'Amount (টাকার পরিমাণ ৳) *',
                        prefixText: '৳ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (double.tryParse((v ?? '').trim()) ?? 0) <= 0 ? 'সঠিক টাকা লিখুন' : null,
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
                    TextFormField(
                      controller: _itemController,
                      decoration: const InputDecoration(
                        labelText: 'বাজারের বিবরণ (Item) *',
                        hintText: 'যেমন: ডিম, মাছ, চাল',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'বিবরণ লিখুন' : null,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _quantityController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'পরিমাণ (ঐচ্ছিক)', border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedUnit,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'একক', border: OutlineInputBorder()),
                            items: VoiceQuantityParser.units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                            onChanged: (v) { if (v != null) setState(() => _selectedUnit = v); },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _selectedPaidBy,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Paid By / পেমেন্ট মাধ্যম', border: OutlineInputBorder()),
                      items: accounts.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (v) { if (v != null) setState(() => _selectedPaidBy = v); },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _noteController,
                      decoration: const InputDecoration(labelText: 'নোট (ঐচ্ছিক)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _amountController,
                      builder: (_, val, _) => BalanceImpactPreviewBox(
                        finance: finance,
                        sourceName: _selectedPaidBy,
                        amount: double.tryParse(val.text.trim()) ?? 0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('মিল বাজার সেভ করুন', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
              style: FilledButton.styleFrom(
                backgroundColor: BrandColors.primary,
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
