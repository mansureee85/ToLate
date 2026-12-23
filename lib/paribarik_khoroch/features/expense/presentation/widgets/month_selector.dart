import 'package:flutter/material.dart';
import '../utils/expense_formatter.dart';

class MonthSelector extends StatelessWidget {
  final DateTime selectedDate;
  final VoidCallback onTap;

  const MonthSelector({
    super.key,
    required this.selectedDate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              ExpenseFormatter.formatMonthYear(selectedDate),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down, color: Color(0xFF64748B), size: 22),
          ],
        ),
      ),
    );
  }
}

