import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/loan_model.dart';

class EditLoanDialog extends StatefulWidget {
  final LoanModel loan;

  const EditLoanDialog({super.key, required this.loan});

  static Future<void> show(BuildContext context, LoanModel loan) {
    return showDialog(
      context: context,
      builder: (_) => EditLoanDialog(loan: loan),
    );
  }

  @override
  State<EditLoanDialog> createState() => _EditLoanDialogState();
}

class _EditLoanDialogState extends State<EditLoanDialog> {
  late final TextEditingController _lenderCtrl;
  late final TextEditingController _totalCtrl;
  late final TextEditingController _remainingCtrl;
  late final TextEditingController _installmentCtrl;
  late final TextEditingController _totalInstCtrl;
  late final TextEditingController _paidInstCtrl;
  late final TextEditingController _noteCtrl;
  DateTime? _startDate;

  bool get _isEmiLoan =>
      widget.loan.loanType.toLowerCase().contains('bank') ||
      widget.loan.loanType.toLowerCase().contains('emi') ||
      widget.loan.hasInstallmentSchedule;

  @override
  void initState() {
    super.initState();
    _lenderCtrl = TextEditingController(text: widget.loan.lender);
    _totalCtrl = TextEditingController(text: widget.loan.originalAmount.toStringAsFixed(0));
    _remainingCtrl = TextEditingController(text: widget.loan.remainingAmount.toStringAsFixed(0));
    _installmentCtrl = TextEditingController(
      text: widget.loan.monthlyInstallment > 0 ? widget.loan.monthlyInstallment.toStringAsFixed(0) : '',
    );
    _totalInstCtrl = TextEditingController(
      text: widget.loan.totalInstallments > 0 ? widget.loan.totalInstallments.toString() : '',
    );
    _paidInstCtrl = TextEditingController(
      text: widget.loan.totalInstallments > 0 ? widget.loan.paidInstallmentsCount.toString() : '',
    );
    _noteCtrl = TextEditingController(text: widget.loan.notes ?? '');
    _startDate = widget.loan.startDate;
  }

  @override
  void dispose() {
    _lenderCtrl.dispose();
    _totalCtrl.dispose();
    _remainingCtrl.dispose();
    _installmentCtrl.dispose();
    _totalInstCtrl.dispose();
    _paidInstCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final lender = _lenderCtrl.text.trim();
    final total = double.tryParse(_totalCtrl.text.trim()) ?? 0;
    final remaining = double.tryParse(_remainingCtrl.text.trim()) ?? total;
    final installment = double.tryParse(_installmentCtrl.text.trim()) ?? 0;
    final totalInst = int.tryParse(_totalInstCtrl.text.trim()) ?? 0;
    final paidInst = (int.tryParse(_paidInstCtrl.text.trim()) ?? 0).clamp(0, totalInst);
    if (lender.isEmpty || total <= 0 || remaining < 0) return;

    final hasSched = _isEmiLoan && totalInst > 0 && installment > 0;
    final nextOpening = hasSched
        ? ((totalInst - paidInst) * installment) + widget.loan.paidAmount
        : remaining + widget.loan.paidAmount;

    final updated = widget.loan.copyWith(
      lender: lender,
      originalAmount: total,
      openingBalance: nextOpening,
      monthlyInstallment: installment,
      totalInstallments: hasSched ? totalInst : widget.loan.totalInstallments,
      initialPaidInstallments: hasSched ? (paidInst - widget.loan.trackedPaidInstallments).clamp(0, totalInst) : widget.loan.initialPaidInstallments,
      isRecurring: installment > 0,
      startDate: _startDate,
      deductionDayOfMonth: _startDate?.day ?? widget.loan.deductionDayOfMonth,
      notes: _noteCtrl.text.trim(),
    );
    await context.read<FinanceProvider>().updateLoan(updated);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('লোন এডিট করুন (Edit Loan)', style: TextStyle(fontSize: 16)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _lenderCtrl,
              decoration: const InputDecoration(labelText: 'Lender / Institution Name'),
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _startDate ?? DateTime.now(),
                  firstDate: DateTime(2015),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) setState(() => _startDate = picked);
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'ধার নেওয়ার তারিখ (Loan Date)',
                  prefixIcon: Icon(Icons.calendar_today, size: 18),
                ),
                child: Text(
                  _startDate != null ? DateFormatter.formatShortDate(_startDate!) : 'তারিখ নির্বাচন করুন',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _totalCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Total Loan Amount (৳)', prefixText: '৳ '),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _remainingCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Remaining Due (৳)', prefixText: '৳ '),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _installmentCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Monthly Installment (৳)', prefixText: '৳ '),
            ),
            if (_isEmiLoan) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _totalInstCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'মোট কিস্তি'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _paidInstCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'পরিশোধিত কিস্তি'),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'কী বাবদ / কারণ (Reason / Notes)',
                hintText: 'যেমন: আইপিএস কেনা বাবদ',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.liabilityPurple),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
