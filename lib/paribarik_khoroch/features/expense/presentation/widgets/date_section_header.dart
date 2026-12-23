import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../utils/expense_formatter.dart';

class DateSectionHeader extends StatelessWidget {
  final DateTime date;
  final double dayTotal;
  final int expenseCount;
  final bool isExpanded;
  final VoidCallback onToggle;

  const DateSectionHeader({
    super.key,
    required this.date,
    required this.dayTotal,
    this.expenseCount = 0,
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final countText = expenseCount > 0
        ? '${ExpenseFormatter.formatDateLine2(date)} · $expenseCount ${expenseCount == 1 ? 'expense' : 'expenses'}'
        : ExpenseFormatter.formatDateLine2(date);

    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(8),
      child: Semantics(
        label: '${ExpenseFormatter.formatDateLine1(date)}, $countText, total ${ExpenseFormatter.formatCurrency(dayTotal)}, ${isExpanded ? "expanded" : "collapsed"}',
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Animated Chevron (▶ to ▼ per Section 2.2)
                  AnimatedRotation(
                    turns: isExpanded ? 0.25 : 0.0, // 0 is right, 0.25 (90 deg) is down
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    child: const Icon(
                      Icons.play_arrow,
                      size: 20,
                      color: BrandColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Date and count
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ExpenseFormatter.formatDateLine1(date),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: BrandColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          countText,
                          style: const TextStyle(
                            fontWeight: FontWeight.normal,
                            fontSize: 12,
                            color: BrandColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Day total (Bold, 15px, right-aligned)
                  Text(
                    ExpenseFormatter.formatCurrency(dayTotal),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: BrandColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(height: 1, color: BrandColors.divider),
            ],
          ),
        ),
      ),
    );
  }
}
