import 'package:flutter/material.dart';
import '../widgets/date_section_header.dart';

class ExpandableDateSection extends StatelessWidget {
  final DateTime date;
  final double dayTotal;
  final int expenseCount;
  final bool isExpanded;
  final VoidCallback onToggle;
  final List<Widget> children;

  const ExpandableDateSection({
    super.key,
    required this.date,
    required this.dayTotal,
    required this.expenseCount,
    required this.isExpanded,
    required this.onToggle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DateSectionHeader(
          date: date,
          dayTotal: dayTotal,
          expenseCount: expenseCount,
          isExpanded: isExpanded,
          onToggle: onToggle,
        ),
        AnimatedSize(
          duration: Duration(milliseconds: isExpanded ? 250 : 200),
          curve: isExpanded ? Curves.easeOutCubic : Curves.easeInCubic,
          alignment: Alignment.topCenter,
          child: isExpanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    children: children,
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}

