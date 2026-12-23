import 'package:flutter/material.dart';
import '../utils/expense_formatter.dart';

class ExpenseDateField extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onDateChanged;

  const ExpenseDateField({
    super.key,
    required this.date,
    required this.onDateChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2020),
          lastDate: now, // Section 5.2: Cannot be in the future
        );
        if (picked != null) {
          onDateChanged(picked);
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'তারিখ *',
          labelStyle: const TextStyle(fontWeight: FontWeight.w600),
          prefixIcon: const Icon(Icons.calendar_today, size: 16, color: Color(0xFF3F51B5)),
          prefixIconConstraints: const BoxConstraints(minWidth: 30),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Text(
          ExpenseFormatter.formatShortDate(date),
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
        ),
      ),
    );
  }
}

