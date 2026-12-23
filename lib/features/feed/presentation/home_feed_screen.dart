import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/widgets/app_loading.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/interaction_repository.dart';
import '../../../data/repositories/property_repository.dart';
import '../../../data/repositories/tenancy_repository.dart';
import '../../../data/repositories/tenant_residence_repository.dart';
import 'feed_filters_sheet.dart';
import 'widgets/category_chips_bar.dart';
import 'widgets/landmark_quick_search_bar.dart';
import 'widgets/property_feed_card.dart';
import 'widgets/shifting_service_ad_banner.dart';

class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  PropertyIntent? _selectedCategory;
  PropertySearchFilter _filter = const PropertySearchFilter();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runOwnerResidenceAutoMatch());
  }

  Future<void> _runOwnerResidenceAutoMatch() async {
    if (!mounted) return;
    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return;
    final propRepo = context.read<PropertyRepository>();
    final tenancyRepo = context.read<TenancyRepository>();
    final resRepo = context.read<TenantResidenceRepository>();

    for (final l in propRepo.getListingsForOwner(user.id)) {
      await resRepo.checkAndNotifyMatchesForOwner(
        ownerUserId: user.id,
        ownerName: user.displayName ?? 'বাড়ির মালিক',
        ownerPhone: user.phoneNumber,
        targetId: l.id,
        targetTitle: l.title,
        buildingId: l.buildingId,
        district: l.district,
        upazilaThana: l.upazilaThana,
        area: l.area,
        addressText: l.addressText,
        tenancyRepo: tenancyRepo,
      );
    }
    for (final b in propRepo.buildings.where((b) => b.ownerUserId == user.id)) {
      await resRepo.checkAndNotifyMatchesForOwner(
        ownerUserId: user.id,
        ownerName: user.displayName ?? 'বাড়ির মালিক',
        ownerPhone: b.contactPhone ?? user.phoneNumber,
        targetId: b.id,
        targetTitle: (b.buildingName ?? b.area).trim(),
        buildingId: b.id,
        district: b.district,
        upazilaThana: b.upazilaThana,
        area: b.area,
        addressText: b.addressText,
        tenancyRepo: tenancyRepo,
      );
    }
  }

  void _openFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FeedFiltersSheet(
        initialFilter: _filter,
        onApply: (newFilter) {
          setState(() => _filter = newFilter);
        },
      ),
    );
  }

  Future<void> _handleVoiceSearch() async {
    final extracted = await VoiceInputSheet.dictateSearch(context);
    if (extracted == null || !mounted) return;

    final params = <String, String>{};
    if (extracted.intent != null) params['intent'] = extracted.intent!.name;
    if (extracted.division != null && extracted.division!.isNotEmpty) {
      params['division'] = extracted.division!;
    }
    if (extracted.district != null && extracted.district!.isNotEmpty) {
      params['district'] = extracted.district!;
    }
    if (extracted.upazilaThana != null && extracted.upazilaThana!.isNotEmpty) {
      params['upazila'] = extracted.upazilaThana!;
    }
    if (extracted.unionWard != null && extracted.unionWard!.isNotEmpty) {
      params['unionWard'] = extracted.unionWard!;
    }
    if (extracted.area != null && extracted.area!.isNotEmpty) {
      params['area'] = extracted.area!;
    }
    if (extracted.minPrice != null) {
      params['minPrice'] = extracted.minPrice!.toInt().toString();
    }
    if (extracted.maxPrice != null) {
      params['maxPrice'] = extracted.maxPrice!.toInt().toString();
    }
    if (extracted.minBedrooms != null) {
      params['bedrooms'] = extracted.minBedrooms.toString();
    }
    if (extracted.minBathrooms != null) {
      params['bathrooms'] = extracted.minBathrooms.toString();
    }
    if (extracted.amenities.isNotEmpty) {
      params['amenities'] = extracted.amenities.join(',');
    }

    if (mounted) {
      if (extracted.transcript.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ভয়েস সার্চ: "${extracted.transcript}"'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
      final uri = Uri(path: RouteNames.searchResults, queryParameters: params);
      context.push(uri.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final propertyRepo = context.watch<PropertyRepository>();
    final aiConfig = context.watch<AiConfigService>();
    final currentUser = context.watch<AuthRepository>().currentUser;
    final interactionRepo = context.watch<InteractionRepository>();
    final unreadChatsCount = currentUser != null
        ? interactionRepo.getTotalUnreadCount(currentUser.id)
        : 0;
    final verificationPendingCount = currentUser != null &&
            (!currentUser.isPhoneVerified || !currentUser.isNidVerified)
        ? 1
        : 0;
    final pendingRequestsCount = currentUser != null
        ? context.watch<TenancyRepository>().pendingOwnerRequestCount(currentUser.id) +
            propertyRepo.getListingsNeedingAvailabilityCheck(currentUser.id).length +
            verificationPendingCount
        : 0;
    final compareCount = propertyRepo.compareListingIds.length;

    // Apply combined category chip and dynamic sheet filter
    final effectiveFilter = PropertySearchFilter(
      intent: _selectedCategory ?? _filter.intent,
      minPrice: _filter.minPrice,
      maxPrice: _filter.maxPrice,
      minBedrooms: _filter.minBedrooms,
      minBathrooms: _filter.minBathrooms,
      floorNumber: _filter.floorNumber,
      requiredAmenities: _filter.requiredAmenities,
    );

    final listings = propertyRepo.searchListings(effectiveFilter);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const AppLogo(size: 34, showShadow: false),
            const SizedBox(width: 10),
            Text(
              'ToLate',
              style: AppTextStyles.headingMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          if (compareCount > 0)
            IconButton(
              icon: Badge(
                label: Text('$compareCount'),
                child: const Icon(Icons.compare_arrows_rounded),
              ),
              tooltip: context.tr('তুলনা করুন', 'Compare'),
              onPressed: () => context.push(RouteNames.compareProperties),
            ),
          if (listings.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.tune_rounded),
              tooltip: context.tr('ফিল্টার করুন', 'Filters'),
              onPressed: _openFilters,
            ),
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.chat_bubble_outline_rounded),
                if (unreadChatsCount > 0)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        unreadChatsCount > 9 ? '9+' : '$unreadChatsCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            tooltip: context.tr('মেসেজ চ্যাট', 'Messages'),
            onPressed: () => context.push(RouteNames.inbox),
          ),
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_none_rounded),
                if (pendingRequestsCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        pendingRequestsCount > 9 ? '9+' : '$pendingRequestsCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            tooltip: 'নোটিফিকেশন',
            onPressed: () => context.push(RouteNames.notifications),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {},
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Offline / Slow-Network Cached Feed Indicator
          if (propertyRepo.isOfflineCachedMode)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              color: Colors.amber.shade100,
              child: Row(
                children: [
                  Icon(Icons.cloud_off_rounded, size: 16, color: Colors.amber.shade900),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.tr(
                        'অফলাইন/ধীরগতির নেটওয়ার্ক — সংরক্ষিত বাসাগুলো দেখানো হচ্ছে',
                        'Offline / slow network — showing cached listings',
                      ),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Quick Search Bar trigger (clean, never truncates placeholder)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: InkWell(
              onTap: () => context.push(RouteNames.searchWizard),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, color: AppColors.primary, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.tr('এলাকা, বাসা বা ফ্ল্যাট খুঁজুন...', 'Search area, house or flat...'),
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (aiConfig.isVoiceEnabled)
                      Tooltip(
                        message: context.tr('বলে খুঁজুন', 'Voice Search'),
                        child: Material(
                          color: AppColors.accentLight,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _handleVoiceSearch,
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(
                                Icons.mic_rounded,
                                color: AppColors.accent,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Category Chips Bar
          CategoryChipsBar(
            selectedIntent: _selectedCategory,
            onIntentSelected: (intent) => setState(() => _selectedCategory = intent),
          ),
          const SizedBox(height: 6),

          // University, Metro & Office Quick Search Strip
          const LandmarkQuickSearchBar(),
          const SizedBox(height: 10),

          // Local Community & Services 4-Tile Quick Grid (Pathao / bKash Style)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('এলাকার সার্ভিসসমূহ', 'Local Services'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _LocalServiceTile(
                        icon: Icons.local_shipping_outlined,
                        color: const Color(0xFFEA580C),
                        label: context.tr('বাসা বদল', 'Shifting'),
                        onTap: () => context.push(RouteNames.shiftingServices),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _LocalServiceTile(
                        icon: Icons.school_outlined,
                        color: const Color(0xFF0F766E),
                        label: context.tr('কিন্ডারগার্টেন', 'Schools'),
                        onTap: () => context.push(RouteNames.kindergartenHub),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _LocalServiceTile(
                        icon: Icons.wifi_rounded,
                        color: const Color(0xFF0284C7),
                        label: context.tr('WiFi / ISP', 'WiFi / ISP'),
                        onTap: () => context.push(RouteNames.wifiIspHub),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _LocalServiceTile(
                        icon: Icons.compare_arrows_rounded,
                        color: const Color(0xFF7C3AED),
                        label: context.tr('বাসা তুলনা', 'Compare'),
                        onTap: () => context.push(RouteNames.compareProperties),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
                ],
              ),
            ),

            // Main Feed List or Real Truthful Empty State
            if (propertyRepo.isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: AppLoading(message: 'বিজ্ঞাপন লোড হচ্ছে...'),
              )
            else if (listings.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight.withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.holiday_village_outlined,
                            size: 36,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.tr('এখনো কোনো বিজ্ঞাপন পাওয়া যায়নি', 'No listings found yet'),
                          style: AppTextStyles.headingSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _selectedCategory != null
                              ? context.tr(
                                  'এই ক্যাটাগরিতে বর্তমানে কোনো প্রকাশিত বিজ্ঞাপন নেই।',
                                  'There are currently no published listings in this category.',
                                )
                              : context.tr(
                                  'আপনার বাসা, ফ্ল্যাট বা মেসের প্রথম বিজ্ঞাপনটি এখনই পোস্ট করুন।',
                                  'Post your first house, flat, or mess listing right now.',
                                ),
                          style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                            label: Text(
                              context.tr('নতুন বিজ্ঞাপন দিন', 'Post New Listing'),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            onPressed: () => context.push(RouteNames.postProperty),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 24),
                sliver: SliverList.builder(
                  itemCount: listings.length,
                  itemBuilder: (context, index) {
                    final listing = listings[index];
                    final isFav = propertyRepo.isFavorite(listing.id);

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PropertyFeedCard(
                          listing: listing,
                          isFavorite: isFav,
                          onFavoriteToggle: () => propertyRepo.toggleFavorite(listing.id),
                          onTap: () => context.push('/property/${listing.id}'),
                        ),
                        if (index == 2) const ShiftingServiceAdBanner(),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LocalServiceTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _LocalServiceTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

