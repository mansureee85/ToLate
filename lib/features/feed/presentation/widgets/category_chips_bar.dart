import 'package:flutter/material.dart';
import '../../../../app/app_colors.dart';
import '../../../../core/constants/property_enums.dart';
import '../../../../core/localization/app_localizations.dart';

/// Horizontal scrollable chips for filtering property intents.
class CategoryChipsBar extends StatelessWidget {
  final PropertyIntent? selectedIntent;
  final ValueChanged<PropertyIntent?> onIntentSelected;

  const CategoryChipsBar({
    super.key,
    required this.selectedIntent,
    required this.onIntentSelected,
  });

  @override
  Widget build(BuildContext context) {
    final intents = [
      null, // All
      PropertyIntent.flatRent,
      PropertyIntent.houseRent,
      PropertyIntent.messSeat,
      PropertyIntent.sublet,
      PropertyIntent.houseWanted,
      PropertyIntent.roomRent,
      PropertyIntent.flatSale,
      PropertyIntent.landSale,
      PropertyIntent.officeRent,
      PropertyIntent.shopRent,
    ];

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: intents.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final intent = intents[index];
          final isSelected = selectedIntent == intent;
          final isEn = context.isEnglish;
          final label = intent == null
              ? context.tr('সকল বিজ্ঞাপন', 'All Listings')
              : intent.displayName(isEn);

          return FilterChip(
            selected: isSelected,
            label: Text(label),
            labelStyle: TextStyle(
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? AppColors.textOnPrimary : context.textPrimary,
            ),
            backgroundColor: context.cardBg,
            selectedColor: Theme.of(context).colorScheme.primary,
            checkmarkColor: AppColors.textOnPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : context.borderCol,
              ),
            ),
            onSelected: (_) => onIntentSelected(isSelected ? null : intent),
          );
        },
      ),
    );
  }
}

