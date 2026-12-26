import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../app/route_names.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../data/data_sources/bangladesh_landmarks_data.dart';
import '../../../../data/data_sources/bangladesh_popular_areas_data.dart';
import '../../../../data/repositories/location_repository.dart';

/// Compact horizontal quick-search strip for Universities, Metro Stations, Medical & Office Hubs,
/// plus a "সব দেখুন" directory connecting all 1,200+ popular areas & 64 districts of Bangladesh.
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

  void _openAllAreasDirectory(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const _AllBangladeshAreasSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 10, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr('জনপ্রিয় এলাকা ও বিশ্ববিদ্যালয়', 'Popular Areas & Universities'),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textSecondary,
                ),
              ),
              InkWell(
                onTap: () => _openAllAreasDirectory(context),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.tr('সব এলাকা দেখুন', 'See All Areas'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 17, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
            ],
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
                backgroundColor: context.isDark
                    ? AppColors.darkSurfaceVariant
                    : const Color(0xFFF0FDF4),
                side: BorderSide(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
                avatar: Icon(_iconFor(lm.category), size: 14, color: Theme.of(context).colorScheme.primary),
                label: Text(
                  context.isEnglish ? lm.labelEn : lm.labelBn,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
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

class _AllBangladeshAreasSheet extends StatefulWidget {
  const _AllBangladeshAreasSheet();

  @override
  State<_AllBangladeshAreasSheet> createState() => _AllBangladeshAreasSheetState();
}

class _AllBangladeshAreasSheetState extends State<_AllBangladeshAreasSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedDistrictId = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locRepo = context.watch<LocationRepository>();
    final districtNameById = <String, String>{
      for (final d in locRepo.districts) d.id: d.nameBn,
    };

    // Distinct district IDs that have popular areas
    final availableDistrictIds = <String>{
      for (final a in kBangladeshPopularAreas) a.districtId,
    }.toList();

    final q = _query.trim().toLowerCase();
    final filteredAreas = kBangladeshPopularAreas.where((a) {
      if (_selectedDistrictId != 'all' && a.districtId != _selectedDistrictId) {
        return false;
      }
      if (q.isEmpty) return true;
      final distName = (districtNameById[a.districtId] ?? '').toLowerCase();
      return a.nameBn.toLowerCase().contains(q) ||
          a.nameEn.toLowerCase().contains(q) ||
          distName.contains(q) ||
          a.aliases.any((al) => al.toLowerCase().contains(q));
    }).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, scrollCtrl) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
            child: Row(
              children: [
                const Icon(Icons.location_city_rounded, color: AppColors.primary, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr(
                      'সারা বাংলাদেশের জনপ্রিয় এলাকা (${kBangladeshPopularAreas.length}+)',
                      'Popular Areas Across Bangladesh (${kBangladeshPopularAreas.length}+)',
                    ),
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: context.tr('এলাকা, মোড় বা জেলার নাম লিখুন (যেমন: লক্ষ্মীপুর, মিরপুর)...', 'Search area, neighborhood or district...'),
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.primary),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: context.subtleBg,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // District filter strip
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(context.tr('সব জেলা', 'All Cities'), style: const TextStyle(fontSize: 12)),
                    selected: _selectedDistrictId == 'all',
                    selectedColor: AppColors.primaryLight,
                    onSelected: (_) => setState(() => _selectedDistrictId = 'all'),
                  ),
                ),
                ...availableDistrictIds.map((id) {
                  final label = districtNameById[id] ?? id.replaceFirst('dist_', '');
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(label, style: const TextStyle(fontSize: 12)),
                      selected: _selectedDistrictId == id,
                      selectedColor: AppColors.primaryLight,
                      onSelected: (_) => setState(() => _selectedDistrictId = id),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Divider(height: 1),
          Expanded(
            child: filteredAreas.isEmpty
                ? Center(
                    child: Text(
                      context.tr('এই নামে কোনো এলাকা পাওয়া যায়নি', 'No matching area found'),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    itemCount: filteredAreas.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 56),
                    itemBuilder: (ctx, index) {
                      final entry = filteredAreas[index];
                      final distBn = districtNameById[entry.districtId] ?? '';
                      return ListTile(
                        dense: true,
                        leading: const CircleAvatar(
                          radius: 16,
                          backgroundColor: Color(0xFFF0FDF4),
                          child: Icon(Icons.place_outlined, size: 17, color: AppColors.primary),
                        ),
                        title: Text(
                          context.isEnglish ? entry.nameEn : entry.nameBn,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        subtitle: Text(
                          distBn.isNotEmpty ? '$distBn • ${entry.nameEn}' : entry.nameEn,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textMuted),
                        onTap: () {
                          Navigator.pop(ctx);
                          final uri = Uri(
                            path: RouteNames.searchResults,
                            queryParameters: {
                              if (distBn.isNotEmpty) 'district': distBn,
                              'area': entry.nameBn,
                            },
                          );
                          context.push(uri.toString());
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
