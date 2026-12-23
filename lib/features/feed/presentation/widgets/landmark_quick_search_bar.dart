import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/app_colors.dart';
import '../../../../app/route_names.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../data/data_sources/bangladesh_landmarks_data.dart';

/// Compact horizontal quick-search strip for Universities, Metro Stations & Office Hubs.
class LandmarkQuickSearchBar extends StatelessWidget {
  const LandmarkQuickSearchBar({super.key});

  IconData _iconFor(String category) {
    switch (category) {
      case 'university':
        return Icons.school_outlined;
      case 'metro':
        return Icons.directions_subway_outlined;
      case 'medical':
        return Icons.local_hospital_outlined;
      default:
        return Icons.business_center_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Text(
            context.tr('জনপ্রিয় এলাকা ও বিশ্ববিদ্যালয়', 'Popular Areas & Universities'),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        SizedBox(
          height: 36,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: BangladeshLandmarksData.popularLandmarks.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final lm = BangladeshLandmarksData.popularLandmarks[index];
              return ActionChip(
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                backgroundColor: const Color(0xFFF0FDF4),
                side: BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
                avatar: Icon(_iconFor(lm.category), size: 14, color: AppColors.primary),
                label: Text(
                  context.isEnglish ? lm.labelEn : lm.labelBn,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                onPressed: () {
                  final uri = Uri(
                    path: RouteNames.searchResults,
                    queryParameters: {
                      'district': lm.districtBn,
                      'area': lm.areaKeywordBn,
                    },
                  );
                  context.push(uri.toString());
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
