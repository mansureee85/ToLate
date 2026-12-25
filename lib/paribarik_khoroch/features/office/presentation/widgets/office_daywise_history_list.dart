import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../expense/presentation/widgets/expandable_date_section.dart';
import 'office_3d_box_card.dart';
import 'office_expense_list_item.dart';

class OfficeDaywiseHistoryList extends StatefulWidget {
  final List<TransactionModel> transactions;
  final String emptyMessage;

  const OfficeDaywiseHistoryList({
    super.key,
    required this.transactions,
    this.emptyMessage = 'এই মাসে এখনো কোনো অফিস খরচ নেই।',
  });

  @override
  State<OfficeDaywiseHistoryList> createState() => _OfficeDaywiseHistoryListState();
}

class _OfficeDaywiseHistoryListState extends State<OfficeDaywiseHistoryList> {
  final Set<String> _expandedDays = {};

  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  @override
  Widget build(BuildContext context) {
    final finance = context.read<FinanceProvider>();
    if (widget.transactions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text(widget.emptyMessage, style: const TextStyle(color: BrandColors.textTertiary)),
        ),
      );
    }

    final Map<String, List<TransactionModel>> grouped = {};
    for (final tx in widget.transactions) {
      grouped.putIfAbsent(_dayKey(tx.date), () => []).add(tx);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: grouped.entries.map((entry) {
        final items = entry.value;
        final dayDate = DateTime(items.first.date.year, items.first.date.month, items.first.date.day);
        final dayTotal = items.fold(0.0, (sum, t) => sum + t.amount);
        final key = entry.key;
        final expanded = _expandedDays.contains(key);

        return ExpandableDateSection(
          date: dayDate,
          dayTotal: dayTotal,
          expenseCount: items.length,
          isExpanded: expanded,
          onToggle: () => setState(() {
            if (expanded) {
              _expandedDays.remove(key);
            } else {
              _expandedDays.add(key);
            }
          }),
          children: items
              .map(
                (tx) => OfficeExpenseListItem(
                  transaction: tx,
                  onTap: () => Office3dBoxCard.showDetailSheet(context, tx, finance),
                ),
              )
              .toList(),
        );
      }).toList(),
    );
  }
}
