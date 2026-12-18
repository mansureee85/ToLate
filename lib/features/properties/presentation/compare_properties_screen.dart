import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/validation/money_validator.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../data/models/property_listing_model.dart';
import '../../../data/repositories/property_repository.dart';

/// Side-by-side comparison screen for up to 3 properties.
class ComparePropertiesScreen extends StatelessWidget {
  const ComparePropertiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final repo = context.watch<PropertyRepository>();
    final items = repo.compareListings;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('পছন্দের বাসা তুলনা', 'Compare Properties')),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: repo.clearCompare,
              child: Text(context.tr('সব মুছুন', 'Clear All')),
            ),
        ],
      ),
      body: items.isEmpty
          ? AppEmptyState(
              icon: Icons.compare_arrows_rounded,
              title: context.tr('তুলনা করার জন্য কোনো বাসা যোগ করা হয়নি', 'No Properties Selected to Compare'),
              message: context.tr(
                'যেকোনো ২ থেকে ৩টি বাসার "তুলনা" বাটনে চাপ দিয়ে এখানে পাশাপাশি ভাড়া, তলা, রুম ও সুবিধা তুলনা করুন।',
                'Tap "Compare" on any 2–3 properties to compare rent, floor, rooms, and amenities side-by-side.',
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (items.length < 2)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.accentLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        context.tr(
                          'পাশাপাশি তুলনা করতে আরও কমপক্ষে ১টি বাসা যোগ করুন (সর্বোচ্চ ৩টি)।',
                          'Add at least 1 more property to compare side-by-side (up to 3).',
                        ),
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: _buildComparisonTable(context, repo, items, isEn),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildComparisonTable(
    BuildContext context,
    PropertyRepository repo,
    List<PropertyListingModel> items,
    bool isEn,
  ) {
    const labelColWidth = 112.0;
    const itemColWidth = 172.0;

    final rows = <_CompareRowSpec>[
      _CompareRowSpec(
        label: context.tr('ভাড়া / মূল্য', 'Rent / Price'),
        valueBuilder: (l) =>
            '${MoneyValidator.formatBdt(l.price)}${l.propertyIntent.isRental ? (isEn ? "/mo" : "/মাস") : ""}',
        highlight: true,
      ),
      _CompareRowSpec(
        label: context.tr('ধরন', 'Category'),
        valueBuilder: (l) => l.propertyIntent.displayName(isEn),
      ),
      _CompareRowSpec(
        label: context.tr('লোকেশন', 'Location'),
        valueBuilder: (l) => '${l.area}, ${l.upazilaThana}, ${l.district}',
      ),
      _CompareRowSpec(
        label: context.tr('তলা / ফ্লোর', 'Floor'),
        valueBuilder: (l) {
          if (l.floorNumber == null) return '-';
          final f = l.floorNumber == 0
              ? context.tr('নিচতলা', 'Ground')
              : context.tr('${l.floorNumber} তলা', 'Floor ${l.floorNumber}');
          if (l.totalBuildingFloors != null && l.totalBuildingFloors! > 0) {
            return '$f / ${l.totalBuildingFloors}';
          }
          return f;
        },
      ),
      _CompareRowSpec(
        label: context.tr('বেড / বাথ', 'Bed / Bath'),
        valueBuilder: (l) => l.bedrooms > 0 || l.bathrooms > 0
            ? (isEn
                ? '${l.bedrooms} Bed • ${l.bathrooms} Bath'
                : '${l.bedrooms} বেড • ${l.bathrooms} বাথ')
            : (l.messRoomType ?? '-'),
      ),
      _CompareRowSpec(
        label: context.tr('বারান্দা / আয়তন', 'Balcony / Size'),
        valueBuilder: (l) {
          final parts = <String>[];
          if (l.balconies > 0) {
            parts.add(isEn ? '${l.balconies} Balc' : '${l.balconies} বারান্দা');
          }
          if (l.areaSqFt > 0) {
            parts.add(isEn ? '${l.areaSqFt.toInt()} sqft' : '${l.areaSqFt.toInt()} বর্গফুট');
          }
          return parts.isEmpty ? '-' : parts.join(' • ');
        },
      ),
      _CompareRowSpec(
        label: context.tr('গ্যাস', 'Gas'),
        valueBuilder: (l) => l.gasType ?? '-',
      ),
      _CompareRowSpec(
        label: context.tr('ভাড়াটিয়া', 'Tenant'),
        valueBuilder: (l) => l.tenantPreference ?? '-',
      ),
      _CompareRowSpec(
        label: context.tr('কবে খালি', 'Available'),
        valueBuilder: (l) => l.availableFromMonth ?? '-',
      ),
      _CompareRowSpec(
        label: context.tr('সুবিধাসমূহ', 'Amenities'),
        valueBuilder: (l) => l.amenities.isEmpty ? '-' : l.amenities.take(4).join(', '),
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with Titles & Remove buttons
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: labelColWidth,
                padding: const EdgeInsets.all(12),
                child: Text(
                  context.tr('বৈশিষ্ট্য', 'Feature'),
                  style: AppTextStyles.headingSmall.copyWith(fontSize: 13),
                ),
              ),
              ...items.map((l) {
                return Container(
                  width: itemColWidth,
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    border: Border(left: BorderSide(color: AppColors.border)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => repo.toggleCompare(l.id),
                            child: const Icon(Icons.close, size: 16, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () => context.push('/property/${l.id}'),
                          child: Text(
                            context.tr('বিস্তারিত', 'View'),
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
          // Spec Rows
          ...rows.asMap().entries.map((entry) {
            final idx = entry.key;
            final spec = entry.value;
            return Container(
              decoration: BoxDecoration(
                color: idx.isEven ? AppColors.surfaceVariant.withValues(alpha: 0.5) : Colors.white,
                border: const Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: labelColWidth,
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      spec.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  ...items.map((l) {
                    return Container(
                      width: itemColWidth,
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        border: Border(left: BorderSide(color: AppColors.border)),
                      ),
                      child: Text(
                        spec.valueBuilder(l),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: spec.highlight ? FontWeight.w800 : FontWeight.w500,
                          color: spec.highlight ? AppColors.primary : AppColors.textPrimary,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _CompareRowSpec {
  final String label;
  final String Function(PropertyListingModel) valueBuilder;
  final bool highlight;

  const _CompareRowSpec({
    required this.label,
    required this.valueBuilder,
    this.highlight = false,
  });
}
