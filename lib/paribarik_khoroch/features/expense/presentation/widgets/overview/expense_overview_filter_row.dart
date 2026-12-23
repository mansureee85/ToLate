import 'package:flutter/material.dart';
import '../../../../../core/constants/family_members.dart';
import '../filter_chips_row.dart';

class ExpenseOverviewFilterRow extends StatelessWidget {
  final String selectedFilter;
  final ValueChanged<String> onSelected;

  const ExpenseOverviewFilterRow({
    super.key,
    required this.selectedFilter,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final filterOptions = [
      'All',
      'Family',
      FamilyMembers.sarmin,
      FamilyMembers.samia,
      FamilyMembers.saria,
      FamilyMembers.mansur,
      FamilyMembers.mayaz,
      FamilyMembers.abba,
      FamilyMembers.manjarul,
    ];

    return FilterChipsRow(
      options: filterOptions,
      selected: selectedFilter,
      onSelected: onSelected,
    );
  }
}

