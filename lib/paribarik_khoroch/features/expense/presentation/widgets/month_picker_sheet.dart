import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MonthPickerSheet extends StatelessWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onMonthSelected;

  const MonthPickerSheet({
    super.key,
    required this.selectedDate,
    required this.onMonthSelected,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final months = List.generate(18, (i) {
      return DateTime(now.year, now.month - i, 1);
    });

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Select Month / মাস নির্বাচন করুন',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            const Divider(),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: months.length,
                itemBuilder: (ctx, i) {
                  final m = months[i];
                  final isSelected = m.year == selectedDate.year && m.month == selectedDate.month;
                  return ListTile(
                    title: Text(
                      DateFormat('MMMM yyyy').format(m),
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? const Color(0xFF3F51B5) : Colors.black87,
                      ),
                    ),
                    trailing: isSelected ? const Icon(Icons.check, color: Color(0xFF3F51B5)) : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      onMonthSelected(m);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

