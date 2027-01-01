import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../data/models/property_listing_model.dart';
import '../../../data/repositories/property_repository.dart';
import '../../feed/presentation/widgets/property_feed_card.dart';

class SearchResultsScreen extends StatefulWidget {
  final Map<String, String> queryParameters;

  const SearchResultsScreen({
    super.key,
    required this.queryParameters,
  });

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  String _sortBy = 'newest'; // newest, priceAsc, priceDesc

  @override
  Widget build(BuildContext context) {
    final propertyRepo = context.watch<PropertyRepository>();

    final intentName = widget.queryParameters['intent'];
    final intent = intentName != null
        ? PropertyIntent.values.firstWhere(
            (e) => e.name == intentName,
            orElse: () => PropertyIntent.flatRent,
          )
        : null;

    final rawAmenities = widget.queryParameters['amenities'];
    final requiredAmenities = rawAmenities != null && rawAmenities.trim().isNotEmpty
        ? rawAmenities.split(',').where((e) => e.trim().isNotEmpty).toList()
        : null;

    final filter = PropertySearchFilter(
      intent: intent,
      division: widget.queryParameters['division'],
      district: widget.queryParameters['district'],
      upazilaThana: widget.queryParameters['upazila'],
      unionWard: widget.queryParameters['unionWard'],
      area: widget.queryParameters['area'],
      minPrice: double.tryParse(widget.queryParameters['minPrice'] ?? ''),
      maxPrice: double.tryParse(widget.queryParameters['maxPrice'] ?? ''),
      minBedrooms: int.tryParse(widget.queryParameters['bedrooms'] ?? ''),
      minBathrooms: int.tryParse(widget.queryParameters['bathrooms'] ?? ''),
      floorNumber: int.tryParse(widget.queryParameters['floor'] ?? ''),
      requiredAmenities: requiredAmenities,
    );

    List<PropertyListingModel> results = propertyRepo.searchListings(filter);

    // Sort
    if (_sortBy == 'priceAsc') {
      results.sort((a, b) => a.price.compareTo(b.price));
    } else if (_sortBy == 'priceDesc') {
      results.sort((a, b) => b.price.compareTo(a.price));
    } else {
      results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          results.isNotEmpty
              ? context.tr('${results.length} টি ফলাফল পাওয়া গেছে', '${results.length} Results Found')
              : context.tr('সার্চ ফলাফল', 'Search Results'),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded),
            tooltip: context.tr('সর্ট করুন', 'Sort'),
            onSelected: (val) => setState(() => _sortBy = val),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'newest', child: Text(context.tr('নতুন বিজ্ঞাপন আগে', 'Newest First'))),
              PopupMenuItem(value: 'priceAsc', child: Text(context.tr('কম ভাড়া/মূল্য আগে', 'Price: Low to High'))),
              PopupMenuItem(value: 'priceDesc', child: Text(context.tr('বেশি ভাড়া/মূল্য আগে', 'Price: High to Low'))),
            ],
          ),
        ],
      ),
      body: results.isEmpty
          ? AppEmptyState(
              icon: Icons.search_off_rounded,
              title: context.tr('আপনার শর্ত অনুযায়ী কোনো প্রপার্টি মেলেনি', 'No Properties Matched Your Filters'),
              message: context.tr(
                'বাজেট বাড়াতে পারেন, নির্দিষ্ট এরিয়ার পরিবর্তে পুরো থানা নির্বাচন করতে পারেন অথবা অন্য ফিল্টার পরিবর্তন করে দেখতে পারেন।',
                'Try increasing your budget, selecting a broader area/thana, or adjusting other filters.',
              ),
              actionLabel: context.tr('সার্চ ফিল্টার পরিবর্তন করুন', 'Adjust Search Filters'),
              onAction: () => Navigator.of(context).pop(),
              secondaryActionLabel: context.tr('নতুন বিজ্ঞাপন পোস্ট করুন', 'Post a New Listing'),
              onSecondaryAction: () => context.push(RouteNames.postProperty),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: results.length,
              itemBuilder: (context, index) {
                final item = results[index];
                return PropertyFeedCard(
                  listing: item,
                  isFavorite: propertyRepo.isFavorite(item.id),
                  onFavoriteToggle: () => propertyRepo.toggleFavorite(item.id),
                  onTap: () => context.push('/property/${item.id}'),
                );
              },
            ),
    );
  }
}

