import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../data/models/expense_model.dart';
import '../widgets/delete_expense_dialog.dart';
import '../widgets/detail/expense_detail_header.dart';
import '../widgets/detail/expense_detail_info_card.dart';
import '../widgets/detail/expense_detail_note_card.dart';
import '../widgets/detail/expense_detail_receipt_section.dart';
import '../widgets/detail/expense_detail_entry_info_card.dart';
import '../widgets/detail/expense_detail_action_buttons.dart';
import '../widgets/detail/receipt_zoom_dialog.dart';
import 'expense_edit_screen.dart';

class ExpenseDetailScreen extends StatefulWidget {
  final ExpenseModel expense;
  final Function(ExpenseModel)? onUpdate;
  final Function(ExpenseModel)? onDelete;

  const ExpenseDetailScreen({
    super.key,
    required this.expense,
    this.onUpdate,
    this.onDelete,
  });

  @override
  State<ExpenseDetailScreen> createState() => _ExpenseDetailScreenState();
}

class _ExpenseDetailScreenState extends State<ExpenseDetailScreen> {
  late ExpenseModel _expense;

  @override
  void initState() {
    super.initState();
    _expense = widget.expense;
  }

  void _openEditScreen() async {
    final updated = await Navigator.push<ExpenseModel>(
      context,
      MaterialPageRoute(builder: (_) => ExpenseEditScreen(expense: _expense)),
    );
    if (updated != null && mounted) {
      setState(() => _expense = updated);
      widget.onUpdate?.call(updated);
    }
  }

  void _duplicateExpense() {
    final copy = _expense.copyWith(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: DateTime.now(),
      note: _expense.note != null && _expense.note!.isNotEmpty
          ? 'Copy of ${_expense.note}'
          : 'Copy of ${_expense.effectiveItem}',
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ExpenseEditScreen(expense: copy)),
    ).then((val) {
      if (val != null) {
        widget.onUpdate?.call(copy);
        if (mounted) Navigator.pop(context);
      }
    });
  }

  void _confirmDelete() async {
    final confirm = await DeleteExpenseDialog.show(context, itemName: _expense.effectiveItem);
    if (confirm == true && mounted) {
      await context.read<FinanceProvider>().deleteTransaction(_expense.id);
      widget.onDelete?.call(_expense);
      if (mounted) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Text('Expense Detail'),
        backgroundColor: Colors.white,
        foregroundColor: BrandColors.textPrimary,
        titleTextStyle: const TextStyle(
          color: BrandColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (val) {
              if (val == 'copy') {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Details copied to clipboard')),
                );
              }
            },
            itemBuilder: (_) => const [PopupMenuItem(value: 'copy', child: Text('Copy details'))],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ExpenseDetailHeader(expense: _expense),
            const SizedBox(height: 16),
            ExpenseDetailInfoCard(expense: _expense),
            const SizedBox(height: 16),
            ExpenseDetailNoteCard(note: _expense.note),
            const SizedBox(height: 16),
            ExpenseDetailReceiptSection(
              receiptUrl: _expense.receiptUrl,
              onZoom: (path) => ReceiptZoomDialog.show(context, path),
            ),
            const SizedBox(height: 16),
            ExpenseDetailEntryInfoCard(enteredBy: _expense.enteredBy, createdAt: _expense.createdAt),
            const SizedBox(height: 24),
            ExpenseDetailActionButtons(
              onEdit: _openEditScreen,
              onDuplicate: _duplicateExpense,
              onDelete: _confirmDelete,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
