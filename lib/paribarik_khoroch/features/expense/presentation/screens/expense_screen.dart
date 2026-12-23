import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../ai/voice/voice_split_parser.dart';
import '../../../../shared/models/transaction_model.dart';
import '../widgets/screen/expense_day_table_card.dart';
import '../widgets/screen/expense_delete_confirm_dialog.dart';
import '../widgets/screen/expense_screen_filter_chips.dart';
import '../widgets/screen/expense_screen_header_summary.dart';
import '../widgets/screen/expense_screen_search_bar.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  String? _filterForWhom;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _confirmDeleteExpense(BuildContext context, TransactionModel item) {
    ExpenseDeleteConfirmDialog.show(context, item, () async {
      await context.read<FinanceProvider>().deleteTransaction(item.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final allExpenses = finance
        .getTransactions()
        .where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)
        .toList();

    // Dynamically collect all available forWhom options
    final Set<String> forWhomSet = {};
    for (final m in finance.familyMembers) {
      if (m.name.trim().isNotEmpty) forWhomSet.add(m.name.trim());
    }
    for (final e in allExpenses) {
      if (e.forWhom != null && e.forWhom!.trim().isNotEmpty) {
        forWhomSet.add(e.forWhom!.trim());
      }
    }
    forWhomSet.remove('Family');
    forWhomSet.remove('Office');
    final List<String> sortedMembers = forWhomSet.toList()..sort();
    final List<String> filterChips = ['All', 'Family', 'Office', ...sortedMembers];

    // Filter by forWhom
    final filteredByWhom = _filterForWhom == null
        ? allExpenses
        : allExpenses.where((t) => VoiceSplitParser.matchesMember(t.forWhom, _filterForWhom!)).toList();

    // Filter by search query
    final query = _searchQuery.trim().toLowerCase();
    final filtered = filteredByWhom.where((t) {
      if (query.isEmpty) return true;
      final item = (t.item ?? '').toLowerCase();
      final cat = (t.category ?? '').toLowerCase();
      final paid = t.paidBy.toLowerCase();
      final forWhom = (t.forWhom ?? '').toLowerCase();
      final note = (t.note ?? '').toLowerCase();
      final amountStr = t.amount.toString();
      return item.contains(query) ||
          cat.contains(query) ||
          paid.contains(query) ||
          forWhom.contains(query) ||
          note.contains(query) ||
          amountStr.contains(query);
    }).toList();

    final totalAmount = filtered.fold(0.0, (sum, t) => sum + t.amount);

    // Group expenses day-by-day
    final Map<String, List<TransactionModel>> dayGroups = {};
    for (final exp in filtered) {
      final dayKey = DateFormat('yyyy-MM-dd').format(exp.date);
      dayGroups.putIfAbsent(dayKey, () => []).add(exp);
    }
    final sortedDayKeys = dayGroups.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(title: const Text('Expense Overview')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.expenseRed,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addExpense),
      ),
      body: Column(
        children: [
          ExpenseScreenHeaderSummary(
            selectedDate: finance.selectedDate,
            totalAmount: totalAmount,
            onAdd: () => Navigator.pushNamed(context, AppRoutes.addExpense),
          ),
          ExpenseScreenSearchBar(
            controller: _searchController,
            query: _searchQuery,
            onChanged: (val) => setState(() => _searchQuery = val),
            onClear: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
          ),
          ExpenseScreenFilterChips(
            chips: filterChips,
            selectedFilter: _filterForWhom,
            onSelected: (val) => setState(() => _filterForWhom = val),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Text(
                  'মোট এন্ট্রি: ${filtered.length} টি (${sortedDayKeys.length} দিন)',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: filtered.isEmpty
                ? EmptyStateView(
                    icon: Icons.receipt_long,
                    title: _searchQuery.isNotEmpty ? 'No Matching Expenses' : 'No Expenses Found',
                    message: _searchQuery.isNotEmpty
                        ? 'No expenses found matching "$_searchQuery".'
                        : 'Record grocery, baby care, medical, transport or family expenses.',
                    buttonLabel: 'Add Expense',
                    onButtonPressed: () => Navigator.pushNamed(context, AppRoutes.addExpense),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: sortedDayKeys.length,
                    itemBuilder: (context, index) {
                      final dayKey = sortedDayKeys[index];
                      final list = dayGroups[dayKey] ?? <TransactionModel>[];
                      return ExpenseDayTableCard(
                        dayExpenses: list,
                        onDelete: (TransactionModel e) => _confirmDeleteExpense(context, e),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
