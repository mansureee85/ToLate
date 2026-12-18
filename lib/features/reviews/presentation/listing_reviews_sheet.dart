import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../data/models/property_listing_model.dart';
import '../../../data/models/tenancy_connection_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/tenancy_repository.dart';
import 'reviews_list_view.dart';
import 'write_review_sheet.dart';

/// Facebook-comment-style bottom sheet for viewing and writing verified tenant reviews.
/// Strictly for rental listings; only owner-approved current or former tenants can write.
class ListingReviewsSheet extends StatelessWidget {
  final PropertyListingModel listing;

  const ListingReviewsSheet({super.key, required this.listing});

  static Future<void> show(BuildContext context, PropertyListingModel listing) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ListingReviewsSheet(listing: listing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reviewCount = context.watch<ReviewRepository>().getReviewCountForProperty(
          listingId: listing.id,
          buildingId: listing.buildingId,
          unitId: listing.unitId,
        );

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Drag handle
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    const Icon(Icons.rate_review_rounded, color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr('ভাড়াটিয়া রিভিউ ($reviewCount)', 'Tenant Reviews ($reviewCount)'),
                        style: AppTextStyles.headingSmall,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Comments-like reviews list
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    ReviewsListView(
                      listingId: listing.id,
                      listingTitle: listing.title,
                      buildingId: listing.buildingId,
                      unitId: listing.unitId,
                      ownerUserId: listing.ownerUserId,
                    ),
                  ],
                ),
              ),

              // Bottom verified-tenant action bar
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  MediaQuery.of(context).padding.bottom + 12,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: TenancyVerificationActionBar(listing: listing),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Reusable Verified Tenant Gate widget used in both the Comments Sheet
/// and PropertyDetailsScreen. Enforces friend-request-style landlord approval.
class TenancyVerificationActionBar extends StatelessWidget {
  final PropertyListingModel listing;

  const TenancyVerificationActionBar({super.key, required this.listing});

  Future<void> _sendRequest(BuildContext context) async {
    final auth = context.read<AuthRepository>();
    if (!auth.isAuthenticated || auth.currentUser == null) {
      context.push(RouteNames.loginPhone);
      return;
    }

    final user = auth.currentUser!;
    try {
      await context.read<TenancyRepository>().sendTenancyRequest(
            listingId: listing.id,
            listingTitle: listing.title,
            buildingId: listing.buildingId,
            unitId: listing.unitId,
            ownerUserId: listing.ownerUserId,
            ownerName: listing.ownerDisplayName ?? 'বাড়ির মালিক',
            tenantUserId: user.id,
            tenantName: user.displayName ?? 'ভাড়াটিয়া',
            tenantPhotoUrl: user.profilePhotoUrl,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.trRead(
                'মালিকের কাছে ভাড়াটিয়া যাচাই অনুরোধ পাঠানো হয়েছে। মালিক গ্রহণ করলে আপনি রিভিউ দিতে পারবেন।',
                'Tenancy verification request sent to the owner. Once accepted, you can write a review.',
              ),
            ),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorMapper.mapToMessage(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthRepository>();
    final tenancyRepo = context.watch<TenancyRepository>();
    final user = auth.currentUser;

    // 1. Not logged in
    if (user == null) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          icon: const Icon(Icons.login_rounded, size: 18),
          label: Text(context.tr('ভাড়াটিয়া হিসেবে যাচাই ও রিভিউ দিতে লগইন করুন', 'Log in to Verify Tenancy & Review')),
          onPressed: () => context.push(RouteNames.loginPhone),
        ),
      );
    }

    // 2. Listing owner
    if (user.id == listing.ownerUserId) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primaryLight.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(Icons.home_work_outlined, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.tr(
                  'এটি আপনার বিজ্ঞাপন। আপনার অনুমোদিত ভাড়াটিয়ারাই এখানে রিভিউ দিতে পারবেন।',
                  'This is your listing. Only your verified tenants can post reviews here.',
                ),
                style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
      );
    }

    final connection = tenancyRepo.getConnectionForTenantAndListing(
      tenantUserId: user.id,
      listingId: listing.id,
      buildingId: listing.buildingId,
      unitId: listing.unitId,
    );

    // 3. Verified current or former tenant -> allowed to write review!
    if (connection != null && connection.canWriteReview) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_rounded, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  connection.isFormerTenant
                      ? context.tr('আপনি এই বাসার প্রাক্তন যাচাইকৃত ভাড়াটিয়া', 'You are a verified former tenant')
                      : context.tr('আপনি এই বাসার যাচাইকৃত ভাড়াটিয়া', 'You are a verified tenant'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
              if (!connection.isFormerTenant)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () async {
                    await tenancyRepo.markTenantMovedOut(connection.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            context.trRead(
                              'প্রাক্তন ভাড়াটিয়া হিসেবে আপডেট হয়েছে। আপনি এখনো রিভিউ দিতে পারবেন।',
                              'Updated as former tenant. You can still write reviews.',
                            ),
                          ),
                        ),
                      );
                    }
                  },
                  child: Text(
                    context.tr('বাসা ছেড়েছি', 'Moved Out'),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            icon: const Icon(Icons.rate_review_outlined, size: 18),
            label: Text(context.tr('রিভিউ লিখুন', 'Write Review')),
            onPressed: () {
              WriteReviewSheet.show(
                context,
                listingId: listing.id,
                buildingId: listing.buildingId,
                unitId: listing.unitId,
                landlordUserId: listing.ownerUserId,
                isFormerTenant: connection.isFormerTenant,
              );
            },
          ),
        ],
      );
    }

    // 4. Pending landlord acceptance
    if (connection != null && connection.status == TenancyConnectionStatus.pending) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.amber.shade300),
        ),
        child: Row(
          children: [
            Icon(Icons.hourglass_top_rounded, size: 18, color: Colors.amber.shade900),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.tr(
                  'ভাড়াটিয়া যাচাই অনুরোধ পাঠানো হয়েছে। মালিক গ্রহণ করলেই রিভিউ দিতে পারবেন।',
                  'Tenancy verification request pending. Once the owner approves, you can post a review.',
                ),
                style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
              ),
            ),
          ],
        ),
      );
    }

    // 5. Not yet verified -> Friend-request-style button
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.tr(
            'শুধুমাত্র যাচাইকৃত ভাড়াটিয়ারাই রিভিউ দিতে পারবেন। আপনি এই বাসায় উঠলে মালিককে অনুরোধ পাঠান:',
            'Only verified tenants can review. If you live here, send a verification request to the owner:',
          ),
          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
          label: Text(context.tr('আমি এখানকার ভাড়াটিয়া (অনুরোধ পাঠান)', 'I am a Tenant Here (Send Request)')),
          onPressed: () => _sendRequest(context),
        ),
      ],
    );
  }
}
