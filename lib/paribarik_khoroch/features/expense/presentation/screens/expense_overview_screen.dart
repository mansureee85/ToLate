import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';
import '../../domain/usecases/delete_expense_usecase.dart';
import '../../domain/usecases/fetch_expense_summary_usecase.dart';
import '../../domain/usecases/fetch_monthly_expenses_usecase.dart';
import '../controllers/expense_overview_controller.dart';
import '../widgets/expense_app_bar.dart';
import '../widgets/month_picker_sheet.dart';
import '../widgets/month_selector.dart';
import '../widgets/overview/expense_overview_filter_row.dart';
import '../widgets/overview/expense_overview_list_content.dart';
import '../widgets/overview/expense_overview_search_bar.dart';
import '../widgets/total_expense_card.dart';
import 'expense_detail_screen.dart';
import 'expense_edit_screen.dart';
import 'expense_entry_screen.dart';

class ExpenseOverviewScreen extends StatefulWidget {
  const ExpenseOverviewScreen({super.key});

  @override
  State<ExpenseOverviewScreen> createState() => _ExpenseOverviewScreenState();
}

class _ExpenseOverviewScreenState extends State<ExpenseOverviewScreen> {
  late final ExpenseOverviewController _controller;
  final Map<String, bool> _expandedSections = {};
  DateTime? _lastObservedFinanceDate;

  @override
  void initState() {
    super.initState();
    final repo = ExpenseRepository.instance;
    _controller = ExpenseOverviewController(
      fetchMonthlyExpenses: FetchMonthlyExpensesUseCase(repo),
      fetchExpenseSummary: FetchExpenseSummaryUseCase(repo),
      deleteExpense: DeleteExpenseUseCase(repo),
      repository: repo,
    );
    _controller.loadExpenses();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final finance = Provider.of<FinanceProvider>(context, listen: false);
    if (_lastObservedFinanceDate == null ||
        _lastObservedFinanceDate!.month != finance.selectedDate.month ||
        _lastObservedFinanceDate!.year != finance.selectedDate.year) {
      _lastObservedFinanceDate = finance.selectedDate;
      if (_controller.selectedDate.month != finance.selectedDate.month ||
          _controller.selectedDate.year != finance.selectedDate.year) {
        _controller.setSelectedDate(finance.selectedDate);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openMonthPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => MonthPickerSheet(
        selectedDate: _controller.selectedDate,
        onMonthSelected: (date) => _controller.setSelectedDate(date),
      ),
    );
  }

  void _navigateToAddExpense() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpenseEntryScreen())).then((_) {
      if (mounted) _controller.loadExpenses();
    });
  }

  void _navigateToEditExpense(ExpenseModel expense) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ExpenseEditScreen(expense: expense))).then((_) {
      if (mounted) _controller.loadExpenses();
    });
  }

  bool _isDateExpanded(DateTime date) {
    final key = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final now = DateTime.now();
    final todayKey = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return _expandedSections[key] ?? (key == todayKey);
  }

  void _toggleDateExpanded(DateTime date) {
    final key = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    if (!mounted) return;
    setState(() => _expandedSections[key] = !_isDateExpanded(date));
  }

  void _navigateToDetailExpense(ExpenseModel expense) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseDetailScreen(
          expense: expense,
          onUpdate: (_) {
            if (mounted) _controller.loadExpenses();
          },
          onDelete: (e) => _handleDelete(e),
        ),
      ),
    ).then((_) {
      if (mounted) _controller.loadExpenses();
    });
  }

  Future<void> _handleDelete(ExpenseModel expense) async {
    final success = await _controller.deleteItem(expense);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${expense.effectiveItem} deleted'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(label: 'Undo', textColor: Colors.amber, onPressed: _controller.undoDelete),
        ),
      );
    }
  }

  void _duplicateExpense(ExpenseModel expense) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseEditScreen(
          expense: expense.copyWith(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            date: DateTime.now(),
            note: expense.note != null && expense.note!.isNotEmpty
                ? 'Copy of ${expense.note}'
                : 'Copy of ${expense.effectiveItem}',
          ),
        ),
      ),
    ).then((_) => _controller.loadExpenses());
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FB),
          appBar: ExpenseAppBar(
            onExportPdf: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Exporting PDF...'))),
            onExportExcel: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Exporting Excel...'))),
            onSort: () {},
            onSettings: () {},
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: MonthSelector(selectedDate: _controller.selectedDate, onTap: _openMonthPicker),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TotalExpenseCard(
                    totalAmount: _controller.totalAmount,
                    transactionCount: _controller.transactionCount,
                    distinctDaysCount: _controller.distinctDaysCount,
                    percentageChange: _controller.momPercentage,
                    previousMonthName: _controller.previousMonthName,
                  ),
                ),
                const SizedBox(height: 16),
                ExpenseOverviewFilterRow(
                  selectedFilter: _controller.selectedFilter,
                  onSelected: _controller.setSelectedFilter,
                ),
                const SizedBox(height: 12),
                ExpenseOverviewSearchBar(
                  query: _controller.searchQuery,
                  onChanged: _controller.setSearchQuery,
                  onClear: () => _controller.setSearchQuery(''),
                ),
                const SizedBox(height: 16),
                ExpenseOverviewListContent(
                  isLoading: _controller.isLoading,
                  errorMessage: _controller.errorMessage,
                  expenses: _controller.filteredExpenses,
                  isDateExpanded: _isDateExpanded,
                  onToggleDateExpanded: _toggleDateExpanded,
                  onRetry: _controller.loadExpenses,
                  onAdd: _navigateToAddExpense,
                  onDetail: _navigateToDetailExpense,
                  onEdit: _navigateToEditExpense,
                  onDelete: _handleDelete,
                  onDuplicate: _duplicateExpense,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }
}
