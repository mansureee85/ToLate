import 'package:flutter/material.dart';
import 'expense_formatter.dart';

enum ChangeType {
  isNew,
  higher,
  lower,
  same,
  noExpense,
}

class ChangeResult {
  final ChangeType type;
  final double diff;
  final double? percentage;
  final String label;
  final String shortLabel;
  final Color color;
  final String symbol;

  const ChangeResult({
    required this.type,
    required this.diff,
    this.percentage,
    required this.label,
    required this.shortLabel,
    required this.color,
    required this.symbol,
  });
}

class ChangeCalculator {
  static const Color orange = Color(0xFFF59E0B);
  static const Color red = Color(0xFFDC2626);
  static const Color green = Color(0xFF16A34A);
  static const Color gray = Color(0xFF9CA3AF);

  static ChangeResult calculate({
    required double current,
    required double previous,
    String? currentMonthName,
  }) {
    final diff = current - previous;

    // Previous = 0, Current > 0 -> New
    if (previous <= 0 && current > 0) {
      return ChangeResult(
        type: ChangeType.isNew,
        diff: diff,
        percentage: null,
        label: '${ExpenseFormatter.formatCurrency(current)} new this month',
        shortLabel: 'New this month',
        color: orange,
        symbol: '🟠',
      );
    }

    // Previous > 0, Current = 0 -> No expense
    if (previous > 0 && current <= 0) {
      return const ChangeResult(
        type: ChangeType.noExpense,
        diff: 0,
        percentage: null,
        label: 'No expense this month',
        shortLabel: 'No expense',
        color: gray,
        symbol: '⚪',
      );
    }

    // Current > Previous -> Higher
    if (current > previous) {
      final pct = previous > 0 ? ((diff / previous) * 100) : 0.0;
      final pctString = '+${pct.toStringAsFixed(0)}%';
      return ChangeResult(
        type: ChangeType.higher,
        diff: diff,
        percentage: pct,
        label: '${ExpenseFormatter.formatCurrency(diff)} higher ($pctString)',
        shortLabel: 'Higher ($pctString)',
        color: red,
        symbol: '🔴',
      );
    }

    // Current < Previous -> Lower
    if (current < previous) {
      final absDiff = diff.abs();
      final pct = previous > 0 ? ((absDiff / previous) * 100) : 0.0;
      final pctString = '-${pct.toStringAsFixed(0)}%';
      return ChangeResult(
        type: ChangeType.lower,
        diff: diff,
        percentage: pct,
        label: '${ExpenseFormatter.formatCurrency(absDiff)} lower ($pctString)',
        shortLabel: 'Lower ($pctString)',
        color: green,
        symbol: '🟢',
      );
    }

    // Current == Previous
    return const ChangeResult(
      type: ChangeType.same,
      diff: 0,
      percentage: 0,
      label: 'Same as previous month',
      shortLabel: 'Same',
      color: gray,
      symbol: '⚪',
    );
  }
}

