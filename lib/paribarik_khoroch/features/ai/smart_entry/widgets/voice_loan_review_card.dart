import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/utils/custom_dropdown_helper.dart';
import '../../voice/voice_loan_parser.dart';

class VoiceLoanReviewCard extends StatelessWidget {
  final TransactionType transactionType;
  final TextEditingController amountController;
  final TextEditingController? purchaseAmountController;
  final TextEditingController? partialPaidController;
  final TextEditingController? totalInstallmentsController;
  final TextEditingController? paidInstallmentsController;
  final TextEditingController? customTypeController;
  final TextEditingController lenderController;
  final TextEditingController installmentController;
  final TextEditingController noteController;
  final DateTime? selectedDate;
  final ValueChanged<DateTime>? onDateChanged;
  final DateTime? partialPaymentDate;
  final ValueChanged<DateTime>? onPartialPaymentDateChanged;
  final String loanType;
  final String accountOption;
  final List<String> accountOptions;
  final ValueChanged<String> onLoanTypeChanged;
  final ValueChanged<String> onAccountChanged;

  const VoiceLoanReviewCard({
    super.key,
    required this.transactionType,
    required this.amountController,
    this.purchaseAmountController,
    this.partialPaidController,
    this.totalInstallmentsController,
    this.paidInstallmentsController,
    this.customTypeController,
    required this.lenderController,
    required this.installmentController,
    required this.noteController,
    this.selectedDate,
    this.onDateChanged,
    this.partialPaymentDate,
    this.onPartialPaymentDateChanged,
    required this.loanType,
    required this.accountOption,
    required this.accountOptions,
    required this.onLoanTypeChanged,
    required this.onAccountChanged,
  });

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider?>();
    final isNewLoan = transactionType == TransactionType.loanTaken;
    final isReceivable = transactionType == TransactionType.loanGiven;
    final isLoanReceived = transactionType == TransactionType.loanReceived;
    final isReward = transactionType == TransactionType.creditCardPayment &&
        (loanType == 'Credit Card Reward' || accountOption == 'Reward Points');
    final dropdownItems = (isNewLoan || isReceivable)
        ? [VoiceLoanParser.noBalanceImpactOption, ...accountOptions]
        : (accountOption == 'Reward Points' ? ['Reward Points', ...accountOptions] : accountOptions);
    final safeAccount = dropdownItems.contains(accountOption) ? accountOption : dropdownItems.first;
    final allLoanTypes = CustomDropdownHelper.options(finance, 'loan_type:', [...VoiceLoanParser.loanTypes, 'Other']);
    final safeLoanType = allLoanTypes.contains(loanType) ? loanType : 'Bank Loan';
    final isEmiLoan = isNewLoan && (safeLoanType == 'Bank Loan' || safeLoanType == 'Credit Card EMI');
    final showPartialSection = (isReceivable || (isNewLoan && safeLoanType == 'Personal Debt')) && partialPaidController != null;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: isReward
                    ? 'রিওয়ার্ডের পরিমাণ (Reward ৳)'
                    : (isLoanReceived
                        ? 'কত টাকা ফেরত পেলেন (Received ৳)'
                        : (isReceivable
                            ? 'পাওনার পরিমাণ (Receivable ৳)'
                            : (isNewLoan && safeLoanType == 'Credit Card Loan'
                                ? 'ক্যাশ / লোন বকেয়া (Cash Advance ৳)'
                                : (isNewLoan ? 'লোনের পরিমাণ (Loan Amount ৳)' : 'কিস্তির পরিমাণ (Installment ৳)')))),
                prefixText: '৳ ',
                border: const OutlineInputBorder(),
              ),
            ),
            if (isNewLoan && safeLoanType == 'Credit Card Loan' && purchaseAmountController != null) ...[
              const SizedBox(height: 12),
              TextField(
                controller: purchaseAmountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'কেনাকাটার বকেয়া (Purchases ৳ — ঐচ্ছিক)',
                  prefixText: '৳ ',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            if (selectedDate != null && onDateChanged != null) ...[
              const SizedBox(height: 14),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate!,
                    firstDate: DateTime(2015),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) onDateChanged!(picked);
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: isReward
                        ? 'রিওয়ার্ডের তারিখ (Reward Date)'
                        : (isReceivable
                            ? 'ধার দেওয়ার তারিখ (Lent Date)'
                            : (isEmiLoan
                                ? 'প্রথম কিস্তির তারিখ (First Installment Date)'
                                : (isNewLoan
                                    ? 'ধার নেওয়ার তারিখ (Loan Date)'
                                    : 'পেমেন্টের তারিখ (Payment Date)'))),
                    prefixIcon: const Icon(Icons.calendar_today, size: 18),
                    border: const OutlineInputBorder(),
                  ),
                  child: Text(
                    DateFormatter.formatShortDate(selectedDate!),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ),
              ),
            ],
            if (showPartialSection) ...[
              const SizedBox(height: 14),
              TextField(
                controller: partialPaidController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: isReceivable
                      ? 'ইতিমধ্যে ফেরত পেয়েছি (ঐচ্ছিক, ৳)'
                      : 'ইতিমধ্যে পরিশোধ করেছি (ঐচ্ছিক, ৳)',
                  prefixText: '৳ ',
                  border: const OutlineInputBorder(),
                ),
              ),
              if (partialPaymentDate != null && onPartialPaymentDateChanged != null)
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: partialPaidController!,
                  builder: (_, val, _) {
                    final partialAmt = double.tryParse(val.text.trim()) ?? 0;
                    if (partialAmt <= 0) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: partialPaymentDate!,
                            firstDate: DateTime(2015),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) onPartialPaymentDateChanged!(picked);
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: isReceivable
                                ? 'পূর্বের প্রাপ্তির তারিখ (Partial Received Date)'
                                : 'পূর্বের পরিশোধের তারিখ (Partial Paid Date)',
                            prefixIcon: const Icon(Icons.history, size: 18),
                            border: const OutlineInputBorder(),
                          ),
                          child: Text(
                            DateFormatter.formatShortDate(partialPaymentDate!),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: lenderController,
              decoration: InputDecoration(
                labelText: isReward
                    ? 'কোন ক্রেডিট কার্ড (Credit Card)'
                    : (isLoanReceived
                        ? 'কার কাছ থেকে ফেরত পেলেন (Person Name)'
                        : (isReceivable
                            ? 'কার কাছে পাবো (Person Name)'
                            : (isNewLoan ? 'কোথা থেকে লোন নিলাম (Lender / Bank / Card)' : 'কোন লোনের কিস্তি (Lender)'))),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'কী বাবদ / কারণ (Reason / Purpose)',
                hintText: 'যেমন: আইপিএস কেনা বাবদ, চিকিৎসার জন্য',
                prefixIcon: Icon(Icons.description_outlined, size: 19),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            if (isNewLoan) ...[
              DropdownButtonFormField<String>(
                value: safeLoanType,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'লোনের ধরন (Loan Type)',
                  border: OutlineInputBorder(),
                ),
                items: allLoanTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (val) {
                  if (val != null) onLoanTypeChanged(val);
                },
              ),
              if (safeLoanType == 'Other' && customTypeController != null) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: customTypeController,
                  decoration: const InputDecoration(
                    labelText: 'নতুন লোনের ধরন লিখুন (পরবর্তীতে ড্রপডাউনে আসবে)',
                    prefixIcon: Icon(Icons.add_circle_outline, size: 19),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
              const SizedBox(height: 14),
            ],
            DropdownButtonFormField<String>(
              value: safeAccount,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: isReward
                    ? 'পরিশোধের মাধ্যম (Source)'
                    : (isLoanReceived
                        ? 'কোন অ্যাকাউন্টে পেলেন (Received To)'
                        : (isReceivable
                            ? 'কোন অ্যাকাউন্ট থেকে দিয়েছি (ঐচ্ছিক)'
                            : (isNewLoan
                                ? 'লোনের টাকা কোথায় গেছে (Received To)'
                                : 'কোন অ্যাকাউন্ট থেকে পরিশোধ হলো (Paid From)'))),
                border: const OutlineInputBorder(),
              ),
              items: dropdownItems
                  .map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (val) {
                if (val != null) onAccountChanged(val);
              },
            ),
            if (isEmiLoan) ...[
              const SizedBox(height: 14),
              TextField(
                controller: installmentController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'মাসিক কিস্তি (Monthly Installment ৳)',
                  prefixText: '৳ ',
                  border: OutlineInputBorder(),
                ),
              ),
              if (totalInstallmentsController != null && paidInstallmentsController != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: totalInstallmentsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'মোট কিস্তি',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: paidInstallmentsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'পরিশোধিত কিস্তি',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
