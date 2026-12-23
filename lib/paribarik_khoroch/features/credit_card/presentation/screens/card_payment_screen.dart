import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/validators/financial_validator.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/credit_card_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';

class CardPaymentScreen extends StatefulWidget {
  final CreditCardModel card;
  const CardPaymentScreen({super.key, required this.card});

  @override
  State<CardPaymentScreen> createState() => _CardPaymentScreenState();
}

class _CardPaymentScreenState extends State<CardPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _paidFrom = AppConstants.accountPubaliBank;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.card.totalOutstanding > 0 ? widget.card.totalOutstanding.toStringAsFixed(0) : '';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  InputDecoration _boxDeco({String? hint, String? prefix, Widget? icon}) => InputDecoration(
        hintText: hint,
        prefixText: prefix,
        prefixIcon: icon,
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
      );

  Widget _labeled(String label, Widget field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 5),
            child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade800)),
          ),
          field,
        ],
      );

  Future<void> _savePayment() async {
    if (!_formKey.currentState!.validate()) return;
    final finance = context.read<FinanceProvider>();
    final amount = double.parse(_amountController.text.trim());

    await finance.addTransaction(TransactionModel(
      id: const Uuid().v4(),
      type: TransactionType.creditCardPayment,
      date: _selectedDate,
      amount: amount,
      paidBy: _paidFrom,
      receivedTo: widget.card.name,
      enteredBy: finance.settings.activeUser,
      referenceId: widget.card.id,
      category: 'Credit Card Payment',
      item: '${widget.card.name} Bill Payment',
      note: _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : null,
    ));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ ${widget.card.name}-এ ${CurrencyFormatter.format(amount)} পরিশোধ হয়েছে!'),
          backgroundColor: AppColors.incomeGreen,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final accounts = <String>{
      ...finance.accounts.map((a) => a.name),
      AppConstants.accountPubaliBank,
      AppConstants.accountMansurPocket,
      AppConstants.accountBkash,
      AppConstants.accountNagad,
      AppConstants.accountRocket,
      AppConstants.accountSarminMoney,
    }.toList();
    if (!accounts.contains(_paidFrom)) _paidFrom = accounts.first;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(title: Text('বিল পরিশোধ: ${widget.card.name}')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${widget.card.name} — মোট বকেয়া', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(CurrencyFormatter.format(widget.card.totalOutstanding), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _labeled(
              'পরিশোধের পরিমাণ (৳)',
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: _boxDeco(prefix: '৳ ', hint: 'যেমন: 10000'),
                validator: FinancialValidator.validateAmount,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(height: 12),
            _labeled(
              'তারিখ (Date)',
              InkWell(
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d != null) setState(() => _selectedDate = d);
                },
                child: InputDecorator(
                  decoration: _boxDeco(icon: const Icon(Icons.calendar_today, size: 17, color: AppColors.incomeGreen)),
                  child: Text(DateFormatter.formatShortDate(_selectedDate), style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _labeled(
              'কোন অ্যাকাউন্ট থেকে পরিশোধ করবেন',
              DropdownButtonFormField<String>(
                value: _paidFrom,
                isExpanded: true,
                decoration: _boxDeco(icon: const Icon(Icons.account_balance_wallet_outlined, size: 18, color: AppColors.incomeGreen)),
                items: accounts.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _paidFrom = val);
                },
              ),
            ),
            const SizedBox(height: 10),
            BalanceImpactPreviewBox(
              finance: finance,
              sourceName: _paidFrom,
              amount: double.tryParse(_amountController.text.trim()) ?? 0,
            ),
            const SizedBox(height: 12),
            _labeled('নোট (ঐচ্ছিক)', TextFormField(controller: _noteController, decoration: _boxDeco(hint: 'যেমন: বিল পরিশোধ'))),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _savePayment,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('বিল পরিশোধ নিশ্চিত করুন', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.incomeGreen,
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
