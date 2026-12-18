import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_loading.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/property_repository.dart';
import '../../../data/repositories/tenancy_repository.dart';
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
    final pendingRequestsCount = currentUser != null
        ? context.watch<TenancyRepository>().pendingOwnerRequestCount(currentUser.id) +
            propertyRepo.getListingsNeedingAvailabilityCheck(currentUser.id).length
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
            icon: const Icon(Icons.forum_outlined),
            tooltip: context.tr('মেসেজ ইনবক্স', 'Inbox'),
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
      body: Column(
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

          // Quick Search Bar trigger
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: InkWell(
              onTap: () => context.push(RouteNames.searchWizard),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.tr('কোথায় বাসা বা ফ্ল্যাট খুঁজছেন?', 'Where are you looking for a home or flat?'),
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (aiConfig.isVoiceEnabled)
                      InkWell(
                        onTap: _handleVoiceSearch,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.accentLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.mic_rounded,
                                color: AppColors.accent,
                                size: 18,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                context.tr('বলে খুঁজুন', 'Voice Search'),
                                style: const TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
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

          // Shifting Service & Pickup Van Promotional Ad Banner
          const ShiftingServiceAdBanner(),

          // Local Community & Services Quick Strip (Kindergartens, WiFi/ISP, Shifting Vans)
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.restaurant_menu_rounded, size: 15, color: AppColors.primary),
                  label: Text(
                    context.tr('মেস মিল ম্যানেজার', 'Mess Meal Manager'),
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  onPressed: () => context.push(RouteNames.messMealManager),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.account_balance_wallet_outlined, size: 15, color: AppColors.primary),
                  label: Text(
                    context.tr('পারিবারিক খরচ', 'Family Finance'),
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  onPressed: () => context.push(RouteNames.familyFinance),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.school_outlined, size: 15, color: AppColors.primary),
                  label: Text(
                    context.tr('এলাকার কিন্ডারগার্টেন', 'Kindergartens'),
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  onPressed: () => context.push(RouteNames.kindergartenHub),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.wifi_rounded, size: 15, color: AppColors.primary),
                  label: Text(
                    context.tr('এলাকার WiFi রেটিং', 'WiFi / ISP Ratings'),
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  onPressed: () => context.push(RouteNames.wifiIspHub),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.local_shipping_outlined, size: 15, color: AppColors.accent),
                  label: Text(
                    context.tr('ভ্যান ও টিম রেটিং', 'Shifting Van Ratings'),
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  onPressed: () => context.push(RouteNames.shiftingServices),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // Main Feed List or Real Truthful Empty State
          Expanded(
            child: propertyRepo.isLoading
                ? const AppLoading(message: 'বিজ্ঞাপন লোড হচ্ছে...')
                : listings.isEmpty
                    ? AppEmptyState(
                        icon: Icons.holiday_village_outlined,
                        title: context.tr('এখনও কোনো বিজ্ঞাপন পাওয়া যায়নি', 'No listings found yet'),
                        message: _selectedCategory != null
                            ? context.tr(
                                'এই ক্যাটাগরিতে বর্তমানে কোনো প্রকাশিত বিজ্ঞাপন নেই।',
                                'There are currently no published listings in this category.',
                              )
                            : context.tr(
                                'আপনার বাসা, ফ্ল্যাট বা মেসের প্রথম বিজ্ঞাপনটি এখনই পোস্ট করুন।',
                                'Post your first house, flat, or mess listing right now.',
                              ),
                        actionLabel: context.tr('নতুন বিজ্ঞাপন দিন', 'Post New Listing'),
                        onAction: () => context.push(RouteNames.postProperty),
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          // Real refresh
                        },
                        child: ListView.builder(
                          padding: const EdgeInsets.only(bottom: 24),
                          itemCount: listings.length,
                          itemBuilder: (context, index) {
                            final listing = listings[index];
                            final isFav = propertyRepo.isFavorite(listing.id);

                            return PropertyFeedCard(
                              listing: listing,
                              isFavorite: isFav,
                              onFavoriteToggle: () => propertyRepo.toggleFavorite(listing.id),
                              onTap: () => context.push('/property/${listing.id}'),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

