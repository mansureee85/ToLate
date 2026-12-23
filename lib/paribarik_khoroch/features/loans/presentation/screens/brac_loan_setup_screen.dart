import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/validators/financial_validator.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/amount_field.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/loan_recording_mode.dart';
import '../../../../shared/models/loan_model.dart';

class BracLoanSetupScreen extends StatefulWidget {
  final LoanModel loan;

  const BracLoanSetupScreen({super.key, required this.loan});

  @override
  State<BracLoanSetupScreen> createState() => _BracLoanSetupScreenState();
}

class _BracLoanSetupScreenState extends State<BracLoanSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _installmentController;
  late final TextEditingController _dayController;
  late LoanRecordingMode _recordingMode;
  late String _deductionFrom;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _installmentController = TextEditingController(text: widget.loan.monthlyInstallment.toStringAsFixed(0));
    _dayController = TextEditingController(text: widget.loan.deductionDayOfMonth.toString());
    _recordingMode = widget.loan.recordingMode;
    _deductionFrom = widget.loan.deductionFrom;
    _isActive = widget.loan.isActive;
  }

  @override
  void dispose() {
    _installmentController.dispose();
    _dayController.dispose();
    super.dispose();
  }

  void _saveSetup() async {
    if (!_formKey.currentState!.validate()) return;

    final finance = context.read<FinanceProvider>();
    final updated = widget.loan.copyWith(
      monthlyInstallment: double.parse(_installmentController.text.trim()),
      deductionDayOfMonth: int.parse(_dayController.text.trim()),
      deductionFrom: _deductionFrom,
      recordingMode: _recordingMode,
      isActive: _isActive,
      isRecurring: true,
    );

    await finance.updateLoan(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('BRAC Bank Loan setup updated successfully')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('BRAC Loan Auto-Deduction Setup')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Section 31 & 31.1 Mandate:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    SizedBox(height: 4),
                    Text(
                      'Salary is deposited into Pubali Bank. BRAC Bank loan deduction is linked to this account.\nYou must choose either Auto Post or Confirm Before Post.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AmountField(
                controller: _installmentController,
                label: 'Monthly Installment (৳, default 21,078)',
                validator: FinancialValidator.validateAmount,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _dayController,
                label: 'Deduction Day of Month (e.g. 5)',
                keyboardType: TextInputType.number,
                prefixIcon: Icons.calendar_today,
                validator: (v) {
                  final parsed = int.tryParse(v ?? '');
                  if (parsed == null || parsed < 1 || parsed > 31) return 'Enter day between 1 and 31';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _deductionFrom,
                decoration: const InputDecoration(labelText: 'Deduction Source Account'),
                items: const [
                  DropdownMenuItem(value: AppConstants.accountPubaliBank, child: Text(AppConstants.accountPubaliBank)),
                  DropdownMenuItem(value: AppConstants.accountMansurPocket, child: Text(AppConstants.accountMansurPocket)),
                ],
                onChanged: (val) => setState(() => _deductionFrom = val ?? AppConstants.accountPubaliBank),
              ),
              const SizedBox(height: 16),
              const Text('Recording Mode (Section 31.1 Mandatory):', style: TextStyle(fontWeight: FontWeight.bold)),
              RadioListTile<LoanRecordingMode>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Confirm Before Post (Default & Safe)'),
                subtitle: const Text('Creates a pending transaction on due date and notifies user to review & confirm.'),
                value: LoanRecordingMode.confirmBeforePost,
                groupValue: _recordingMode,
                onChanged: (val) => setState(() => _recordingMode = val!),
              ),
              RadioListTile<LoanRecordingMode>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto Post'),
                subtitle: const Text('Automatically records Pubali Bank → BRAC Loan Payment deduction on the scheduled date.'),
                value: LoanRecordingMode.autoPost,
                groupValue: _recordingMode,
                onChanged: (val) => setState(() => _recordingMode = val!),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Recurring Deduction Active'),
                value: _isActive,
                onChanged: (val) => setState(() => _isActive = val),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saveSetup,
                icon: const Icon(Icons.check),
                label: const Text('Save Setup', style: TextStyle(fontSize: 16)),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

