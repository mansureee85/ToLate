import 'package:flutter/material.dart';
import '../../../../app/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';

/// Interactive star rating component (1 to 5 stars), safe inside narrow dialogs.
class StarRatingSelector extends StatelessWidget {
  final double rating;
  final ValueChanged<double> onRatingChanged;
  final String label;

  const StarRatingSelector({
    super.key,
    required this.rating,
    required this.onRatingChanged,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${rating.toStringAsFixed(1)} ${context.tr("/ ৫.০", "/ 5.0")}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(5, (index) {
              final starValue = index + 1.0;
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => onRatingChanged(starValue),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Icon(
                    rating >= starValue ? Icons.star_rounded : Icons.star_border_rounded,
                    color: Colors.amber,
                    size: 28,
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

