import 'package:flutter/material.dart';
import '../../../data/models/expense_model.dart';
import '../../utils/expense_grouping_util.dart';
import '../expandable_date_section.dart';
import '../expense_empty_state.dart';
import '../expense_entry_card.dart';
import '../expense_error_state.dart';
import '../expense_loading_skeleton.dart';

class ExpenseOverviewListContent extends StatelessWidget {
  final bool isLoading;
  final String? errorMessage;
  final List<ExpenseModel> expenses;
  final bool Function(DateTime) isDateExpanded;
  final ValueChanged<DateTime> onToggleDateExpanded;
  final VoidCallback onRetry;
  final VoidCallback onAdd;
  final ValueChanged<ExpenseModel> onDetail;
  final ValueChanged<ExpenseModel> onEdit;
  final ValueChanged<ExpenseModel> onDelete;
  final ValueChanged<ExpenseModel> onDuplicate;

  const ExpenseOverviewListContent({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.expenses,
    required this.isDateExpanded,
    required this.onToggleDateExpanded,
    required this.onRetry,
    required this.onAdd,
    required this.onDetail,
    required this.onEdit,
    required this.onDelete,
    required this.onDuplicate,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: ExpenseLoadingSkeleton(),
      );
    }

    if (errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: ExpenseErrorState(onRetry: onRetry),
      );
    }

    if (expenses.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ExpenseEmptyState(onAddPressed: onAdd),
      );
    }

    final dayGroups = ExpenseGroupingUtil.groupByDay(expenses);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: dayGroups.map((group) {
        final isExpanded = isDateExpanded(group.date);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ExpandableDateSection(
            date: group.date,
            dayTotal: group.totalAmount,
            expenseCount: group.items.length,
            isExpanded: isExpanded,
            onToggle: () => onToggleDateExpanded(group.date),
            children: group.items.map((expense) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ExpenseEntryCard(
                  expense: expense,
                  onDetail: () => onDetail(expense),
                  onEdit: () => onEdit(expense),
                  onDelete: () => onDelete(expense),
                  onDuplicate: () => onDuplicate(expense),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}
