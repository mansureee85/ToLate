import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/loan_recording_mode.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/loan_model.dart';
import '../../../../shared/models/receivable_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/utils/custom_dropdown_helper.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';
import '../../../ai/smart_entry/widgets/voice_loan_review_card.dart';
import '../../../ai/voice/voice_loan_parser.dart';

class AddLoanScreen extends StatefulWidget {
  final bool initialIsMoneyIOwe;
  final String? initialLoanType;
  final String? initialAccountOption;
  final bool lockMode;

  const AddLoanScreen({
    super.key,
    this.initialIsMoneyIOwe = true,
    this.initialLoanType,
    this.initialAccountOption,
    this.lockMode = false,
  });

  @override
  State<AddLoanScreen> createState() => _AddLoanScreenState();
}

class _AddLoanScreenState extends State<AddLoanScreen> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _partialPaidController = TextEditingController();
  final _installmentController = TextEditingController();
  final _totalInstallmentsController = TextEditingController();
  final _paidInstallmentsController = TextEditingController();
  final _notesController = TextEditingController();
  final _customTypeController = TextEditingController();

  late bool _isMoneyIOwe;
  late String _loanType;
  DateTime _loanDate = DateTime.now();
  DateTime _partialPaymentDate = DateTime.now();
  String _accountOption = AppConstants.accountMansurPocket;

  @override
  void initState() {
    super.initState();
    _isMoneyIOwe = widget.initialIsMoneyIOwe;
    _loanType = widget.initialLoanType ?? (_isMoneyIOwe ? 'Personal Debt' : 'Personal Lent');
    if (widget.initialAccountOption != null && widget.initialAccountOption!.isNotEmpty) {
      _accountOption = widget.initialAccountOption!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _partialPaidController.dispose();
    _installmentController.dispose();
    _totalInstallmentsController.dispose();
    _paidInstallmentsController.dispose();
    _notesController.dispose();
    _customTypeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final totalAmount = double.tryParse(_amountController.text.trim()) ?? 0;
    final name = _nameController.text.trim();
    if (totalAmount <= 0 || name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সঠিক নাম ও টাকার পরিমাণ লিখুন।')),
      );
      return;
    }

    final finance = context.read<FinanceProvider>();
    final partialPaid = (double.tryParse(_partialPaidController.text.trim()) ?? 0).clamp(0.0, totalAmount);
    final remaining = (totalAmount - partialPaid).clamp(0.0, double.infinity);

    String finalType = _loanType;
    if (_loanType == 'Other' && _customTypeController.text.trim().isNotEmpty) {
      finalType = _customTypeController.text.trim();
      await CustomDropdownHelper.save(finance, 'loan_type:', finalType);
    }

    final hasBalanceImpact = _accountOption != VoiceLoanParser.noBalanceImpactOption;
    final note = _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null;

    if (_isMoneyIOwe) {
      final isEmi = finalType == 'Bank Loan' || finalType == 'Credit Card EMI';
      final isCardLoan = finalType == 'Credit Card Loan';
      if (isCardLoan && finance.creditCards.isNotEmpty) {
        final firstWord = name.toLowerCase().split(' ').first;
        final matchedCard = finance.creditCards.firstWhere(
          (c) => firstWord.isNotEmpty && c.name.toLowerCase().contains(firstWord),
          orElse: () => finance.creditCards.first,
        );
        await finance.addTransaction(TransactionModel(
          id: const Uuid().v4(),
          type: TransactionType.creditCardCashAdvance,
          date: _loanDate,
          amount: remaining,
          paidBy: matchedCard.name,
          receivedTo: hasBalanceImpact ? _accountOption : AppConstants.accountMansurPocket,
          enteredBy: finance.settings.activeUser,
          referenceId: matchedCard.id,
          category: 'Credit Card Loan',
          item: '${matchedCard.name} Cash Advance',
          note: note,
        ));
      } else {
        final loanId = const Uuid().v4();
        await finance.addLoan(LoanModel(
          id: loanId,
          lender: name,
          loanType: finalType,
          originalAmount: totalAmount,
          openingBalance: remaining,
          monthlyInstallment: isEmi ? (double.tryParse(_installmentController.text.trim()) ?? 0) : 0,
          totalInstallments: isEmi ? (int.tryParse(_totalInstallmentsController.text.trim()) ?? 0) : 0,
          initialPaidInstallments: isEmi ? (int.tryParse(_paidInstallmentsController.text.trim()) ?? 0) : 0,
          recordingMode: LoanRecordingMode.confirmBeforePost,
          isRecurring: isEmi,
          startDate: _loanDate,
          notes: note,
        ));
        if (hasBalanceImpact) {
          await finance.addTransaction(TransactionModel(
            id: const Uuid().v4(),
            type: TransactionType.loanTaken,
            date: _loanDate,
            amount: totalAmount,
            paidBy: name,
            receivedTo: _accountOption,
            enteredBy: finance.settings.activeUser,
            referenceId: loanId,
            category: finalType,
            item: '$name থেকে ধার',
            note: note,
          ));
        }
        if (partialPaid > 0) {
          await finance.addTransaction(TransactionModel(
            id: const Uuid().v4(),
            type: TransactionType.loanRepayment,
            date: _partialPaymentDate,
            amount: partialPaid,
            paidBy: VoiceLoanParser.noBalanceImpactOption,
            receivedTo: name,
            enteredBy: finance.settings.activeUser,
            referenceId: loanId,
            category: 'Loan Repayment',
            item: '$name — পূর্বের পরিশোধ',
            note: note,
          ));
        }
      }
    } else {
      final recId = const Uuid().v4();
      await finance.addReceivable(ReceivableModel(
        id: recId,
        personName: name,
        originalAmount: totalAmount,
        openingBalance: totalAmount,
        receivedAmount: partialPaid,
        date: _loanDate,
        purpose: note ?? finalType,
        notes: note,
      ));
      if (hasBalanceImpact) {
        await finance.addTransaction(TransactionModel(
          id: const Uuid().v4(),
          type: TransactionType.loanGiven,
          date: _loanDate,
          amount: totalAmount,
          paidBy: _accountOption,
          receivedTo: name,
          enteredBy: finance.settings.activeUser,
          referenceId: recId,
          category: 'Receivable',
          item: '$name-কে ধার',
          note: note,
        ));
      }
    }

    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final accountOptions = <String>{
      ...finance.accounts.map((a) => a.name),
      ...finance.creditCards.map((c) => c.name),
      AppConstants.accountMansurPocket,
      AppConstants.accountPubaliBank,
      AppConstants.accountBkash,
      AppConstants.accountNagad,
      AppConstants.accountRocket,
      AppConstants.accountSarminMoney,
    }.toList();

    final txType = _isMoneyIOwe ? TransactionType.loanTaken : TransactionType.loanGiven;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: Text(_isMoneyIOwe ? 'লোন / ধার যুক্ত করুন (Debt)' : 'পাওনা যুক্ত করুন (Lent)'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (!widget.lockMode) ...[
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('ধার নিয়েছি (Debt)')),
                ButtonSegment(value: false, label: Text('ধার দিয়েছি (Lent)')),
              ],
              selected: {_isMoneyIOwe},
              onSelectionChanged: (val) => setState(() {
                _isMoneyIOwe = val.first;
                _loanType = _isMoneyIOwe ? 'Personal Debt' : 'Personal Lent';
              }),
            ),
            const SizedBox(height: 12),
          ],
          VoiceLoanReviewCard(
            transactionType: txType,
            amountController: _amountController,
            partialPaidController: _partialPaidController,
            totalInstallmentsController: _totalInstallmentsController,
            paidInstallmentsController: _paidInstallmentsController,
            customTypeController: _customTypeController,
            lenderController: _nameController,
            installmentController: _installmentController,
            noteController: _notesController,
            selectedDate: _loanDate,
            onDateChanged: (d) => setState(() => _loanDate = d),
            partialPaymentDate: _partialPaymentDate,
            onPartialPaymentDateChanged: (d) => setState(() => _partialPaymentDate = d),
            loanType: _loanType,
            accountOption: _accountOption,
            accountOptions: accountOptions,
            onLoanTypeChanged: (val) => setState(() => _loanType = val),
            onAccountChanged: (val) => setState(() => _accountOption = val),
          ),
          if (_accountOption != VoiceLoanParser.noBalanceImpactOption)
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _amountController,
              builder: (_, val, _) => BalanceImpactPreviewBox(
                finance: finance,
                sourceName: _accountOption,
                amount: double.tryParse(val.text.trim()) ?? 0,
                isIncoming: _isMoneyIOwe,
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(
              _isMoneyIOwe ? 'Save to Loans (লোনের ঘরে সেভ করুন)' : 'Save to Receivables (পাওনার ঘরে সেভ করুন)',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _isMoneyIOwe ? AppColors.liabilityPurple : const Color(0xFF00796B),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
