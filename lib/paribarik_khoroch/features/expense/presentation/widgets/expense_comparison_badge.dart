import 'package:flutter/material.dart';

class ExpenseComparisonBadge extends StatelessWidget {
  final double? percentageChange;
  final String? previousMonthName;

  const ExpenseComparisonBadge({
    super.key,
    required this.percentageChange,
    this.previousMonthName,
  });

  @override
  Widget build(BuildContext context) {
    if (percentageChange == null) return const SizedBox.shrink();

    final isLower = percentageChange! < 0;
    final isHigher = percentageChange! > 0;
    final absPct = percentageChange!.abs().toStringAsFixed(0);
    final monthLabel = previousMonthName ?? 'prev month';

    final color = isLower ? const Color(0xFF16A34A) : (isHigher ? const Color(0xFFDC2626) : Colors.grey);
    final icon = isLower ? '▼' : (isHigher ? '▲' : '•');
    final direction = isLower ? 'lower' : (isHigher ? 'higher' : 'same as');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$icon $absPct% $direction than $monthLabel',
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

