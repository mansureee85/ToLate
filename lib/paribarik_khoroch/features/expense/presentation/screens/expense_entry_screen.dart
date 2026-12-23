import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/widgets/transport_location_field.dart';
import '../../ai/receipt_parser.dart';
import '../../ai/receipt_review_screen.dart';
import '../../data/repositories/expense_repository.dart';
import '../../domain/usecases/create_expense_usecase.dart';
import '../../services/receipt_image_helper.dart';
import '../controllers/expense_form_controller.dart';
import '../widgets/expense_form_body.dart';

class ExpenseEntryScreen extends StatefulWidget {
  final String? initialPaidBy;
  final String? initialForWhom;
  final String? initialCategory;
  final double? initialAmount;
  final DateTime? initialDate;
  final String? initialItem;
  final String? initialNote;

  const ExpenseEntryScreen({
    super.key,
    this.initialPaidBy,
    this.initialForWhom,
    this.initialCategory,
    this.initialAmount,
    this.initialDate,
    this.initialItem,
    this.initialNote,
  });

  @override
  State<ExpenseEntryScreen> createState() => _ExpenseEntryScreenState();
}

class _ExpenseEntryScreenState extends State<ExpenseEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ExpenseFormController _controller;
  bool _isScanningReceipt = false;

  @override
  void initState() {
    super.initState();
    final repo = ExpenseRepository.instance;
    _controller = ExpenseFormController(createUseCase: CreateExpenseUseCase(repo), repository: repo);
    _controller.initForCreate();
    if (widget.initialAmount != null && widget.initialAmount! > 0) {
      _controller.amountController.text = widget.initialAmount! % 1 == 0
          ? widget.initialAmount!.toInt().toString()
          : widget.initialAmount!.toStringAsFixed(2);
    }
    if (widget.initialDate != null) _controller.setDate(widget.initialDate!);
    if (widget.initialForWhom != null) _controller.setForWhom(widget.initialForWhom!);
    if (widget.initialCategory != null) _controller.setCategory(widget.initialCategory!);
    if (widget.initialItem != null) _controller.itemController.text = widget.initialItem!;
    if (widget.initialNote != null) _controller.noteController.text = widget.initialNote!;
    if (!AppConstants.isSarminLockedBuild && widget.initialPaidBy != null) {
      _controller.setPaidBy(widget.initialPaidBy!);
    }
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
        final finance = context.read<FinanceProvider>();
        await TransportLocationHelper.rememberFromText(finance, _controller.itemController.text);
        await finance.init();
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense saved successfully!')));
      Navigator.pop(context, true);
    } else if (_controller.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_controller.errorMessage!), backgroundColor: Colors.red));
    }
  }

  Future<void> _readReceiptImage(String path) async {
    setState(() => _isScanningReceipt = true);
    final parsed = await ReceiptParser.parseReceipt(filePath: path);
    if (!mounted) return;
    setState(() => _isScanningReceipt = false);

    if (parsed.totalAmount <= 0 && parsed.items.isEmpty && (parsed.itemSummary == null || parsed.itemSummary!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ছবি থেকে তথ্য পড়া যায়নি — অনুগ্রহ করে হাতে লিখুন।')),
      );
      return;
    }

    if (parsed.items.length >= 2) {
      final confirmed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => ReceiptReviewScreen(parsedResult: parsed, imagePath: path)),
      );
      if (confirmed == true && mounted) Navigator.pop(context, true);
      return;
    }

    if (parsed.totalAmount > 0) {
      _controller.amountController.text = parsed.totalAmount % 1 == 0
          ? parsed.totalAmount.toStringAsFixed(0)
          : parsed.totalAmount.toStringAsFixed(2);
    }
    _controller.setDate(parsed.date);
    if (parsed.category != null && parsed.category!.isNotEmpty) {
      _controller.setCategory(parsed.category!);
    }
    if (parsed.itemSummary != null && parsed.itemSummary!.isNotEmpty) {
      _controller.itemController.text = parsed.itemSummary!;
    } else if (parsed.merchant != null && parsed.merchant!.isNotEmpty) {
      _controller.itemController.text = parsed.merchant!;
    }
    final noteParts = <String>[
      if (parsed.merchant != null && parsed.merchant!.isNotEmpty) parsed.merchant!,
      if (parsed.note != null && parsed.note!.isNotEmpty) parsed.note!,
    ];
    if (noteParts.isNotEmpty) {
      _controller.noteController.text = noteParts.join(' — ');
    }
    if (!AppConstants.isSarminLockedBuild && parsed.paidBy != null && parsed.paidBy!.isNotEmpty) {
      _controller.setPaidBy(parsed.paidBy!);
    }
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✨ AI ছবি পড়ে ৳${parsed.totalAmount.toStringAsFixed(0)} ও বিবরণ বসিয়ে দিয়েছে!'),
        backgroundColor: Colors.green.shade700,
      ),
    );
  }

  Future<void> _handleScanAI() async {
    final existingPath = _controller.receiptUrl;
    final path = (existingPath != null && existingPath.isNotEmpty)
        ? existingPath
        : await ReceiptImageHelper.pickImageFromGallery();
    if (path == null || !mounted) return;
    _controller.setReceipt(path);
    await _readReceiptImage(path);
  }

  Future<void> _handleReceiptPicked(String? path) async {
    _controller.setReceipt(path);
    if (path != null && path.isNotEmpty) {
      await _readReceiptImage(path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF4F6FA),
          appBar: AppBar(title: const Text('খরচ যুক্ত করুন (Add Expense)')),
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
                onPressed: (_controller.isSaving || _isScanningReceipt) ? null : _submit,
                child: _controller.isSaving
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Save Expense / খরচ সংরক্ষণ করুন', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          body: Stack(
            children: [
              ExpenseFormBody(
                formKey: _formKey,
                controller: _controller,
                onUiChanged: () => setState(() {}),
                onScanAI: _handleScanAI,
                onReceiptPicked: _handleReceiptPicked,
              ),
              if (_isScanningReceipt)
                Container(
                  color: Colors.black45,
                  child: const Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 12),
                            Text('✨ Gemini AI ছবি পড়ছে...', style: TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
