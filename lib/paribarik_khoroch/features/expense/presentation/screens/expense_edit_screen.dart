import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';
import '../../domain/usecases/update_expense_usecase.dart';
import '../controllers/expense_form_controller.dart';
import '../widgets/expense_form_body.dart';

class ExpenseEditScreen extends StatefulWidget {
  final ExpenseModel expense;
  const ExpenseEditScreen({super.key, required this.expense});

  @override
  State<ExpenseEditScreen> createState() => _ExpenseEditScreenState();
}

class _ExpenseEditScreenState extends State<ExpenseEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ExpenseFormController _controller;

  @override
  void initState() {
    super.initState();
    final repo = ExpenseRepository.instance;
    _controller = ExpenseFormController(updateUseCase: UpdateExpenseUseCase(repo), repository: repo);
    _controller.initForEdit(widget.expense);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final success = await _controller.save();
    if (!mounted) return;
    if (success) {
      try {
        await context.read<FinanceProvider>().init();
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('খরচ সফলভাবে আপডেট হয়েছে!')));
      Navigator.pop<ExpenseModel>(context, _controller.lastSavedExpense ?? _controller.buildExpenseModel());
    } else if (_controller.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_controller.errorMessage!), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF4F6FA),
          appBar: AppBar(title: const Text('খরচ সম্পাদনা (Edit Expense)')),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, -2))],
              ),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3F51B5),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _controller.isSaving ? null : _submit,
                child: _controller.isSaving
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Update Expense / আপডেট করুন', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          body: ExpenseFormBody(
            formKey: _formKey,
            controller: _controller,
            onUiChanged: () => setState(() {}),
          ),
        );
      },
    );
  }
}
