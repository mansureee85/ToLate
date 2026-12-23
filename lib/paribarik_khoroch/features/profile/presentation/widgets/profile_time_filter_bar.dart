import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/profile_time_filter.dart';

class ProfileTimeFilterBar extends StatelessWidget {
  final ProfileTimeFilter selectedFilter;
  final ValueChanged<ProfileTimeFilter> onFilterChanged;
  final VoidCallback onSelectCustomRange;

  const ProfileTimeFilterBar({
    super.key,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.onSelectCustomRange,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: ProfileTimeFilter.values.map((filter) {
          final isSelected = selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter.labelBangla),
              selected: isSelected,
              selectedColor: AppColors.primary.withOpacity(0.15),
              labelStyle: TextStyle(
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12.5,
              ),
              onSelected: (_) {
                if (filter == ProfileTimeFilter.custom) {
                  onSelectCustomRange();
                } else {
                  onFilterChanged(filter);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}

