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
import '../../../../shared/models/loan_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';
import '../widgets/loan_remaining_preview_box.dart';

class LoanRepaymentScreen extends StatefulWidget {
  final LoanModel loan;
  const LoanRepaymentScreen({super.key, required this.loan});

  @override
  State<LoanRepaymentScreen> createState() => _LoanRepaymentScreenState();
}

class _LoanRepaymentScreenState extends State<LoanRepaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime _paymentDate = DateTime.now();
  String _paidFrom = AppConstants.accountPubaliBank;

  @override
  void initState() {
    super.initState();
    if (widget.loan.monthlyInstallment > 0) {
      _amountController.text = widget.loan.monthlyInstallment.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveRepayment() async {
    if (!_formKey.currentState!.validate()) return;
    final finance = context.read<FinanceProvider>();
    final amount = double.parse(_amountController.text.trim());

    await finance.addTransaction(TransactionModel(
      id: const Uuid().v4(),
      type: TransactionType.loanRepayment,
      date: _paymentDate,
      amount: amount,
      paidBy: _paidFrom,
      enteredBy: finance.settings.activeUser,
      referenceId: widget.loan.id,
      category: 'Loan Repayment',
      item: '${widget.loan.lender} Payment',
      note: _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : null,
    ));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ ${widget.loan.lender}-এ ${CurrencyFormatter.format(amount)} পরিশোধ সেভ হয়েছে!'),
          backgroundColor: AppColors.incomeGreen,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final allWallets = <String>{
      ...finance.accounts.map((a) => a.name),
      AppConstants.accountPubaliBank,
      AppConstants.accountMansurPocket,
      AppConstants.accountBkash,
      AppConstants.accountNagad,
      AppConstants.accountRocket,
      AppConstants.accountSarminMoney,
    }.toList();
    if (!allWallets.contains(_paidFrom)) _paidFrom = allWallets.first;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(title: Text('ঋণ পরিশোধ: ${widget.loan.lender}')),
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.purple.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.purple.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('মোট বাকি (${widget.loan.lender})', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          Text(
                            CurrencyFormatter.format((widget.loan.openingBalance - widget.loan.paidAmount).clamp(0.0, double.infinity)),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5, color: AppColors.liabilityPurple),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      decoration: const InputDecoration(
                        labelText: 'কিস্তি / পরিশোধের পরিমাণ (৳) *',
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
                          initialDate: _paymentDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) setState(() => _paymentDate = picked);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'পেমেন্টের তারিখ (Payment Date)',
                          prefixIcon: Icon(Icons.calendar_today, size: 18),
                          border: OutlineInputBorder(),
                        ),
                        child: Text(DateFormatter.formatShortDate(_paymentDate), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    InputDecorator(
                      decoration: const InputDecoration(labelText: 'কোন লোনের কিস্তি (Lender)', border: OutlineInputBorder()),
                      child: Text(widget.loan.lender, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _noteController,
                      decoration: const InputDecoration(
                        labelText: 'কী বাবদ / নোট (Reason / Notes)',
                        prefixIcon: Icon(Icons.description_outlined, size: 18),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _paidFrom,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'কোন অ্যাকাউন্ট থেকে পরিশোধ হলো (Paid From)',
                        border: OutlineInputBorder(),
                      ),
                      items: allWallets.map((w) => DropdownMenuItem(value: w, child: Text(w, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (v) { if (v != null) setState(() => _paidFrom = v); },
                    ),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _amountController,
                      builder: (_, val, _) {
                        final payAmt = double.tryParse(val.text.trim()) ?? 0;
                        final beforeRem = (widget.loan.openingBalance - widget.loan.paidAmount).clamp(0.0, double.infinity);
                        return Column(
                          children: [
                            LoanRemainingPreviewBox(
                              lenderName: widget.loan.lender,
                              currentRemaining: beforeRem,
                              payAmount: payAmt,
                            ),
                            BalanceImpactPreviewBox(
                              finance: finance,
                              sourceName: _paidFrom,
                              amount: payAmt,
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saveRepayment,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Save Loan Repayment (কিস্তি পরিশোধ সেভ করুন)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.liabilityPurple,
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
