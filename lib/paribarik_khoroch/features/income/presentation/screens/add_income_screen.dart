import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/validators/financial_validator.dart';
import '../../../../core/widgets/other_text_field.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/utils/custom_dropdown_helper.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';

class AddIncomeScreen extends StatefulWidget {
  const AddIncomeScreen({super.key});

  @override
  State<AddIncomeScreen> createState() => _AddIncomeScreenState();
}

class _AddIncomeScreenState extends State<AddIncomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _customSourceController = TextEditingController();
  final _customAccountController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String? _applicableMonthKey;
  String _selectedIncomeType = 'Salary';
  String _selectedReceivedTo = AppConstants.accountPubaliBank;

  static const _baseIncomeTypes = ['Salary', 'Bonus', 'TDA', 'Tiffin Bill', 'Allowance', 'Other Income'];
  static const _baseAccounts = [
    AppConstants.accountPubaliBank,
    AppConstants.accountMansurPocket,
    AppConstants.accountSarminMoney,
    AppConstants.accountBkash,
    AppConstants.accountNagad,
    AppConstants.accountRocket,
    'Other',
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _customSourceController.dispose();
    _customAccountController.dispose();
    super.dispose();
  }

  Future<void> _saveIncome() async {
    if (!_formKey.currentState!.validate()) return;
    final finance = context.read<FinanceProvider>();
    final amount = double.parse(_amountController.text.trim());

    String finalIncomeType = _selectedIncomeType;
    if (_selectedIncomeType == 'Other Income' && _customSourceController.text.trim().isNotEmpty) {
      finalIncomeType = _customSourceController.text.trim();
      await finance.addCustomOtherValue('incomeSource', finalIncomeType);
      await CustomDropdownHelper.save(finance, 'inc_src:', finalIncomeType);
    }

    String finalReceivedTo = _selectedReceivedTo;
    if (_selectedReceivedTo == 'Other' && _customAccountController.text.trim().isNotEmpty) {
      finalReceivedTo = _customAccountController.text.trim();
      await finance.addCustomOtherValue('paymentSource', finalReceivedTo);
      await CustomDropdownHelper.save(finance, 'inc_acc:', finalReceivedTo);
    }

    final currDate = _selectedDate;
    final currKey = '${currDate.year}-${currDate.month.toString().padLeft(2, '0')}';
    final nextDate = DateTime(currDate.year, currDate.month + 1, 1);
    final nextKey = '${nextDate.year}-${nextDate.month.toString().padLeft(2, '0')}';
    final resolvedMonth = _applicableMonthKey ?? (currDate.day >= 25 ? nextKey : currKey);

    await finance.addTransaction(TransactionModel(
      id: const Uuid().v4(),
      type: TransactionType.income,
      date: _selectedDate,
      accountingMonth: resolvedMonth,
      amount: amount,
      paidBy: finalIncomeType,
      receivedTo: finalReceivedTo,
      enteredBy: finance.settings.activeUser,
      category: finalIncomeType,
      item: finalIncomeType,
      note: _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : null,
    ));

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final allTypes = CustomDropdownHelper.options(
      finance,
      'inc_src:',
      [..._baseIncomeTypes, ...finance.settings.customIncomeSources],
      otherLabel: 'Other Income',
    );
    final allAccounts = CustomDropdownHelper.options(finance, 'inc_acc:', _baseAccounts);

    final currDate = _selectedDate;
    final currKey = '${currDate.year}-${currDate.month.toString().padLeft(2, '0')}';
    final nextDate = DateTime(currDate.year, currDate.month + 1, 1);
    final nextKey = '${nextDate.year}-${nextDate.month.toString().padLeft(2, '0')}';
    final prevDate = DateTime(currDate.year, currDate.month - 1, 1);
    final prevKey = '${prevDate.year}-${prevDate.month.toString().padLeft(2, '0')}';
    final selectedMonthKey = _applicableMonthKey ?? (currDate.day >= 25 ? nextKey : currKey);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(title: const Text('আয় যুক্ত করুন (Add Income)')),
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
                      validator: FinancialValidator.validateAmount,
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) setState(() => _selectedDate = picked);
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
                      value: allTypes.contains(_selectedIncomeType) ? _selectedIncomeType : allTypes.first,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'আয়ের উৎস (Income Source)', border: OutlineInputBorder()),
                      items: allTypes.map((t) => DropdownMenuItem(value: t, child: Text(t, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (val) => setState(() => _selectedIncomeType = val ?? 'Salary'),
                    ),
                    if (_selectedIncomeType == 'Other Income') ...[
                      const SizedBox(height: 10),
                      OtherTextField(controller: _customSourceController, label: 'নতুন আয়ের উৎস লিখুন', hint: 'যেমন: Freelance, ভাড়া'),
                    ],
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: allAccounts.contains(_selectedReceivedTo) ? _selectedReceivedTo : allAccounts.first,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'কোন অ্যাকাউন্টে জমা হবে (Received To)', border: OutlineInputBorder()),
                      items: allAccounts.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (val) => setState(() => _selectedReceivedTo = val ?? AppConstants.accountPubaliBank),
                    ),
                    if (_selectedReceivedTo == 'Other') ...[
                      const SizedBox(height: 10),
                      OtherTextField(controller: _customAccountController, label: 'নতুন অ্যাকাউন্টের নাম লিখুন', hint: 'যেমন: City Bank'),
                    ],
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: selectedMonthKey,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'প্রযোজ্য মাস (Accounting Month)', border: OutlineInputBorder()),
                      items: [
                        DropdownMenuItem(value: currKey, child: Text('${DateFormatter.formatMonthYear(currDate)} (চলতি মাস)', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: nextKey, child: Text('${DateFormatter.formatMonthYear(nextDate)} (পরবর্তী মাস)', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: prevKey, child: Text('${DateFormatter.formatMonthYear(prevDate)} (পূর্বের বকেয়া)', overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (val) => setState(() => _applicableMonthKey = val),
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
                        sourceName: _selectedReceivedTo,
                        amount: double.tryParse(val.text.trim()) ?? 0,
                        isIncoming: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saveIncome,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('আয় সেভ করুন (Save Income)', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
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
