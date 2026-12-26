import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../app/app_text_styles.dart';
import '../../../../core/constants/property_enums.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/media/app_image_helper.dart';
import '../../../../core/services/contact_share_helper.dart';
import '../../../../core/services/maps_link_helper.dart';
import '../../../../core/validation/money_validator.dart';
import '../../../../data/models/property_listing_model.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/review_repository.dart';
import '../../../../data/repositories/social_post_repository.dart';
import '../../../properties/presentation/widgets/tolet_poster_sheet.dart';
import '../../../reviews/presentation/listing_reviews_sheet.dart';
import 'post_comments_sheet.dart';

/// Facebook-post-style Property Feed Card.
/// - If photos/video exist: shows them cleanly under the post text.
/// - If NO photos/video exist: shows a clean text post with ZERO fake stock images.
/// - For rentals: includes Facebook-comment-style "রিভিউ (N)" button.
/// - For land/flat buy-sell: hides review button cleanly.
class PropertyFeedCard extends StatelessWidget {
  final PropertyListingModel listing;
  final VoidCallback onTap;
  final VoidCallback onFavoriteToggle;
  final bool isFavorite;
  final VoidCallback? onShare;

  const PropertyFeedCard({
    super.key,
    required this.listing,
    required this.onTap,
    required this.onFavoriteToggle,
    this.isFavorite = false,
    this.onShare,
  });

  String _relativeTime(DateTime dateTime, bool isEn) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return isEn ? 'Just now' : 'এইমাত্র';
    if (diff.inHours < 1) {
      return isEn ? '${diff.inMinutes}m ago' : '${diff.inMinutes} মিনিট আগে';
    }
    if (diff.inDays < 1) {
      return isEn ? '${diff.inHours}h ago' : '${diff.inHours} ঘণ্টা আগে';
    }
    if (diff.inDays < 7) {
      return isEn ? '${diff.inDays}d ago' : '${diff.inDays} দিন আগে';
    }
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  /// Collapses accidental repeated adjacent words/phrases like "Kasia Danga Kasia Danga".
  String _dedupeText(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed.replaceAllMapped(
      RegExp(r'\b(.{3,}?)\s+\1\b', caseSensitive: false),
      (m) => m.group(1)!,
    );
  }

  List<String> _buildQuickSpecs(bool isEn) {
    final specs = <String>[];
    if (listing.landQuantity != null && listing.landQuantity! > 0) {
      final qty = listing.landQuantity! % 1 == 0
          ? listing.landQuantity!.toInt().toString()
          : listing.landQuantity!.toStringAsFixed(1);
      final unit = isEn
          ? (listing.landUnit?.labelEn ?? 'Decimal')
          : (listing.landUnit?.labelBn ?? 'শতাংশ');
      specs.add('$qty $unit');
    }
    if (listing.bedrooms > 0) {
      specs.add(isEn ? '${listing.bedrooms} Bed' : '${listing.bedrooms} বেড');
    }
    if (listing.bathrooms > 0) {
      specs.add(isEn ? '${listing.bathrooms} Bath' : '${listing.bathrooms} বাথ');
    }
    if (listing.balconies > 0) {
      specs.add(isEn ? '${listing.balconies} Balcony' : '${listing.balconies} বারান্দা');
    }
    if (listing.areaSqFt > 0) {
      specs.add(
        isEn
            ? '${listing.areaSqFt.toInt()} sq ft'
            : '${listing.areaSqFt.toInt()} বর্গফুট',
      );
    }
    if (listing.floorNumber != null) {
      final floorStr = listing.floorNumber == 0
          ? (isEn ? 'Ground' : 'নিচতলা')
          : (isEn ? 'Floor ${listing.floorNumber}' : '${listing.floorNumber} তলা');
      final totalStr = (listing.totalBuildingFloors != null && listing.totalBuildingFloors! > 0)
          ? (isEn
              ? ' / ${listing.totalBuildingFloors}-Story'
              : ' / ${listing.totalBuildingFloors} তলা ভবন')
          : '';
      specs.add('$floorStr$totalStr');
    }
    if (listing.messRoomType != null && listing.messRoomType!.isNotEmpty) {
      specs.add(listing.messRoomType!);
    }
    if (listing.availableSeats != null && listing.availableSeats! > 0) {
      specs.add(
        isEn
            ? '${listing.availableSeats} seat(s) free'
            : '${listing.availableSeats} সিট খালি',
      );
    }
    if (listing.mealSystem != null && listing.mealSystem!.isNotEmpty) {
      specs.add(listing.mealSystem!);
    }
    if (listing.tenantPreference != null &&
        listing.tenantPreference!.isNotEmpty &&
        listing.tenantPreference != 'যেকোনো') {
      specs.add(listing.tenantPreference!);
    }
    if (listing.availableFromMonth != null && listing.availableFromMonth!.isNotEmpty) {
      specs.add(
        isEn
            ? 'Available: ${listing.availableFromMonth}'
            : 'খালি: ${listing.availableFromMonth}',
      );
    }
    if (listing.gasType != null && listing.gasType!.isNotEmpty) {
      specs.add(listing.gasType!);
    }
    return specs;
  }

  void _showShareSheet(BuildContext context) {
    final currentUid = context.read<AuthRepository>().currentUser?.id;
    final isOwnPost = currentUid != null && currentUid == listing.ownerUserId;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('বিজ্ঞাপন শেয়ার করুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            if (isOwnPost)
              ListTile(
                leading: const Icon(Icons.auto_awesome_rounded, color: AppColors.accent),
                title: Text(
                  listing.propertyIntent == PropertyIntent.houseWanted
                      ? 'রঙিন বাসা চাই পোস্টার তৈরি করুন'
                      : 'অটো টু-লেট পোস্টার তৈরি করুন',
                ),
                subtitle: const Text('৮টি রঙের ব্যানার তৈরি করে পোস্ট বা শেয়ার করুন'),
                onTap: () {
                  Navigator.pop(ctx);
                  ToLetPosterSheet.show(context, listing);
                },
              ),
            ListTile(
              leading: const Icon(Icons.chat_rounded, color: Colors.green),
              title: const Text('WhatsApp-এ শেয়ার করুন'),
              onTap: () {
                Navigator.pop(ctx);
                ContactShareHelper.shareListingViaWhatsApp(listing);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded, color: AppColors.primary),
              title: const Text('বিজ্ঞাপনের তথ্য কপি করুন (Facebook / SMS)'),
              onTap: () {
                Navigator.pop(ctx);
                ContactShareHelper.copyListingShareText(context, listing);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final isRental = listing.propertyIntent.isRental;
    final isHouseWanted = listing.propertyIntent == PropertyIntent.houseWanted;
    final reviewCount = isRental
        ? context.watch<ReviewRepository>().getReviewCountForProperty(
              listingId: listing.id,
              buildingId: listing.buildingId,
              unitId: listing.unitId,
            )
        : 0;

    final ownerName = (listing.ownerDisplayName != null &&
            listing.ownerDisplayName!.trim().isNotEmpty)
        ? listing.ownerDisplayName!.trim()
        : (isHouseWanted
            ? (isEn ? 'House Seeker' : 'ভাড়াটিয়া')
            : (isEn ? 'Property Owner' : 'বাড়ির মালিক'));
    final ownerInitial = ownerName.isNotEmpty ? ownerName[0].toUpperCase() : 'ম';
    final ownerAvatarProvider = AppImageHelper.provider(listing.ownerPhotoUrl);
    final hasPhotos = listing.photoUrls.isNotEmpty;
    final hasVideo = listing.videoUrl != null && listing.videoUrl!.isNotEmpty;
    final hasMapLocation = (listing.googleMapsUrl != null && listing.googleMapsUrl!.isNotEmpty) ||
        (listing.latitude != null && listing.longitude != null);
    final specs = _buildQuickSpecs(isEn);
    final cleanArea = _dedupeText(listing.area);
    final cleanTitle = _dedupeText(listing.title);
    final cleanDescription = _dedupeText(listing.description);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Facebook-style Post Header (Avatar, Owner Name, Time, Location, Intent Badge)
            if (listing.isFeatured || listing.isOccupiedOrSold)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                color: listing.isOccupiedOrSold
                    ? Colors.red.shade50
                    : Colors.amber.shade50,
                child: Row(
                  children: [
                    Icon(
                      listing.isOccupiedOrSold
                          ? Icons.block_rounded
                          : Icons.workspace_premium_rounded,
                      size: 14,
                      color: listing.isOccupiedOrSold
                          ? Colors.red.shade700
                          : Colors.amber.shade900,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      listing.isOccupiedOrSold
                          ? (isRental
                              ? (isEn ? 'Rented Out' : 'ভাড়া হয়ে গেছে')
                              : (isEn ? 'Sold Out' : 'বিক্রি হয়ে গেছে'))
                          : (isEn ? 'Featured Listing' : 'ফিচার্ড বিজ্ঞাপন'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: listing.isOccupiedOrSold
                            ? Colors.red.shade700
                            : Colors.amber.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.primaryLight,
                    backgroundImage: ownerAvatarProvider,
                    child: ownerAvatarProvider == null
                        ? Text(
                            ownerInitial,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                              fontSize: 16,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 4,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              ownerName,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: context.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (listing.verificationBadges.isNotEmpty)
                              const Icon(
                                Icons.verified_rounded,
                                size: 14,
                                color: AppColors.verifiedBadge,
                              ),
                            if (!isHouseWanted)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: listing.isDirectOwner
                                      ? context.primaryTint
                                      : (context.isDark
                                          ? Colors.blue.withValues(alpha: 0.2)
                                          : Colors.blue.shade50),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  listing.isDirectOwner
                                      ? (isEn ? 'Direct Owner' : 'সরাসরি মালিক')
                                      : (isEn ? 'Agent' : 'এজেন্ট'),
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: listing.isDirectOwner
                                        ? Theme.of(context).colorScheme.primary
                                        : (context.isDark
                                            ? Colors.lightBlueAccent
                                            : Colors.blue.shade700),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_relativeTime(listing.publishedAt ?? listing.createdAt, isEn)} • $cleanArea, ${listing.district}',
                          style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: context.primaryTint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      listing.propertyIntent.displayName(isEn),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Post Text Body (Price, Title, Description, Specs — looks great with or without media)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          '${MoneyValidator.formatBdt(listing.price)}${isRental ? (isEn ? ' /mo' : ' /মাস') : ''}',
                          style: AppTextStyles.price,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (listing.isPriceNegotiable) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: context.isDark
                                ? Colors.amber.withValues(alpha: 0.18)
                                : Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.amber.shade300),
                          ),
                          child: Text(
                            isEn ? 'Negotiable' : 'আলোচনা সাপেক্ষ',
                            style: TextStyle(
                              fontSize: 10,
                              color: context.isDark
                                  ? Colors.amber.shade300
                                  : Colors.amber.shade900,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cleanTitle,
                    style: AppTextStyles.headingSmall.copyWith(fontSize: 15.5),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (cleanDescription.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      cleanDescription,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: context.textPrimary,
                        height: 1.45,
                      ),
                      maxLines: (hasPhotos || hasVideo) ? 3 : 5,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 14, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '$cleanArea, ${listing.upazilaThana}, ${listing.district}',
                          style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (hasMapLocation)
                        InkWell(
                          onTap: () => MapsLinkHelper.openGoogleMaps(
                            googleMapsUrl: listing.googleMapsUrl,
                            latitude: listing.latitude,
                            longitude: listing.longitude,
                            fallbackQuery:
                                '${listing.area}, ${listing.upazilaThana}, ${listing.district}, Bangladesh',
                          ),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.map_rounded, size: 12, color: Colors.blue.shade700),
                                const SizedBox(width: 3),
                                Text(
                                  isEn ? 'Map' : 'ম্যাপ',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.blue.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (specs.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: context.subtleBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        specs.join('  •  '),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // 3. Optional Media Section (ONLY shown if user actually attached photo or video)
            if (hasPhotos && AppImageHelper.provider(listing.photoUrls.first) != null)
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image(
                      image: AppImageHelper.provider(listing.photoUrls.first)!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                  if (listing.photoUrls.length > 1)
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '+${listing.photoUrls.length - 1} ছবি',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  if (hasVideo)
                    Positioned(
                      bottom: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.videocam_rounded, size: 14, color: Colors.white),
                            SizedBox(width: 4),
                            Text('ভিডিও আছে', style: TextStyle(color: Colors.white, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                ],
              )
            else if (hasVideo)
              Container(
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 28),
                    SizedBox(width: 8),
                    Text(
                      'ভিডিও যুক্ত আছে — দেখতে ক্লিক করুন',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ],
                ),
              ),

            const Divider(height: 1),

            // 3.5 Facebook-style Stats Bar (Likes, Comments, Verified Reviews & Eye-Icon View Count)
            Builder(
              builder: (context) {
                SocialPostRepository? socialRepo;
                String currentUserId = 'guest';
                String? currentUserName;
                try {
                  socialRepo = context.watch<SocialPostRepository>();
                } catch (_) {}
                try {
                  final u = context.watch<AuthRepository>().currentUser;
                  currentUserId = u?.id ?? 'guest';
                  currentUserName = u?.displayName;
                } catch (_) {}

                final likeCount = socialRepo?.getLikeCount(listing.id) ?? 0;
                final isLiked = socialRepo?.isLikedBy(listing.id, currentUserId) ?? false;
                final commentCount = socialRepo?.getCommentCount(listing.id) ?? 0;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      child: Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (likeCount > 0)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.thumb_up_alt_rounded, size: 13, color: AppColors.primary),
                                      const SizedBox(width: 4),
                                      Text('$likeCount', style: AppTextStyles.bodySmall.copyWith(fontSize: 11.5)),
                                    ],
                                  ),
                                if (commentCount > 0)
                                  Text(
                                    context.tr(
                                      '$commentCount কমেন্ট',
                                      commentCount == 1 ? '1 comment' : '$commentCount comments',
                                    ),
                                    style: AppTextStyles.bodySmall.copyWith(fontSize: 11.5),
                                  ),
                                if (isRental)
                                  InkWell(
                                    onTap: () => ListingReviewsSheet.show(context, listing),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.verified_user_outlined, size: 13, color: AppColors.primary),
                                        const SizedBox(width: 3),
                                        Text(
                                          reviewCount > 0
                                              ? context.tr('রিভিউ ($reviewCount)', 'Reviews ($reviewCount)')
                                              : context.tr('ভাড়াটিয়া রিভিউ', 'Tenant Reviews'),
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Eye icon showing how many people viewed this post
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.visibility_outlined, size: 14, color: AppColors.textMuted),
                              const SizedBox(width: 4),
                              Text(
                                '${listing.viewCount}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    // 4. Facebook-style 4-Button Footer Bar (Like, Comment, Share, Save)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: _PostActionButton(
                              icon: isLiked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
                              label: context.tr('লাইক', 'Like'),
                              color: isLiked ? Theme.of(context).colorScheme.primary : context.textSecondary,
                              onTap: () => socialRepo?.toggleLike(
                                listing.id,
                                currentUserId,
                                actorName: currentUserName,
                                ownerUserId: listing.ownerUserId,
                                postTitle: cleanTitle,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _PostActionButton(
                              icon: Icons.chat_bubble_outline_rounded,
                              label: context.tr('কমেন্ট', 'Comment'),
                              color: context.textSecondary,
                              onTap: () => PostCommentsSheet.show(
                                context,
                                targetId: listing.id,
                                title: cleanTitle,
                                ownerName: listing.ownerDisplayName,
                                ownerUserId: listing.ownerUserId,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _PostActionButton(
                              icon: Icons.share_outlined,
                              label: context.tr('শেয়ার', 'Share'),
                              color: context.textSecondary,
                              onTap: () {
                                socialRepo?.recordShare(listing.id);
                                _showShareSheet(context);
                              },
                            ),
                          ),
                          Expanded(
                            child: _PostActionButton(
                              icon: isFavorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                              label: isFavorite
                                  ? context.tr('সেভড', 'Saved')
                                  : context.tr('সেভ', 'Save'),
                              color: isFavorite ? AppColors.accent : context.textSecondary,
                              onTap: onFavoriteToggle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PostActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _PostActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
