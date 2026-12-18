import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../data/models/review_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/interaction_repository.dart';
import '../../../data/repositories/review_repository.dart';

/// Facebook-comment-style verified tenant reviews list with Tenant ↔ Tenant messaging.
class ReviewsListView extends StatelessWidget {
  final String? listingId;
  final String? listingTitle;
  final String? buildingId;
  final String? unitId;
  final String? ownerUserId;

  const ReviewsListView({
    super.key,
    this.listingId,
    this.listingTitle,
    this.buildingId,
    this.unitId,
    this.ownerUserId,
  });

  @override
  Widget build(BuildContext context) {
    final reviewRepo = context.watch<ReviewRepository>();
    final currentUser = context.watch<AuthRepository>().currentUser;
    final reviews = reviewRepo.getReviewsForProperty(
      listingId: listingId,
      buildingId: buildingId,
      unitId: unitId,
    );

    if (reviews.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.textMuted, size: 32),
            const SizedBox(height: 8),
            Text(
              context.tr('এখনো কোনো ভাড়াটিয়া রিভিউ দেননি।', 'No tenant reviews yet.'),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr(
                'এই বাসার যাচাইকৃত বর্তমান বা প্রাক্তন ভাড়াটিয়ারাই কেবল রিভিউ দিতে পারবেন।',
                'Only verified current or former tenants of this home can write reviews.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return Column(
      children: reviews
          .map(
            (review) => _CommentReviewBubble(
              review: review,
              listingId: listingId ?? review.listingId ?? '',
              listingTitle: listingTitle ?? 'ভাড়ার বাসা',
              canMessageReviewer: currentUser == null || currentUser.id != review.authorUserId,
              canOwnerReply: currentUser != null &&
                  ownerUserId != null &&
                  currentUser.id == ownerUserId &&
                  review.ownerReply == null,
            ),
          )
          .toList(),
    );
  }
}

class _CommentReviewBubble extends StatelessWidget {
  final ReviewModel review;
  final String listingId;
  final String listingTitle;
  final bool canMessageReviewer;
  final bool canOwnerReply;

  const _CommentReviewBubble({
    required this.review,
    required this.listingId,
    required this.listingTitle,
    required this.canMessageReviewer,
    required this.canOwnerReply,
  });

  Future<void> _startTenantChat(BuildContext context) async {
    final auth = context.read<AuthRepository>();
    if (!auth.isAuthenticated || auth.currentUser == null) {
      context.push(RouteNames.loginPhone);
      return;
    }

    final user = auth.currentUser!;
    final conv = await context.read<InteractionRepository>().startOrGetDirectConversation(
          currentUserId: user.id,
          currentUserName: user.displayName ?? 'ভাড়াটিয়া',
          otherUserId: review.authorUserId,
          otherUserName: review.authorDisplayName,
          listingId: listingId,
          listingTitle: listingTitle,
          isTenantToTenant: true,
        );

    if (context.mounted) {
      context.push('/chat/${conv.id}');
    }
  }

  String _formatDate(BuildContext context, DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return context.tr('এইমাত্র', 'Just now');
    if (diff.inHours < 1) return context.tr('${diff.inMinutes} মিনিট আগে', '${diff.inMinutes}m ago');
    if (diff.inDays < 1) return context.tr('${diff.inHours} ঘণ্টা আগে', '${diff.inHours}h ago');
    if (diff.inDays < 7) return context.tr('${diff.inDays} দিন আগে', '${diff.inDays}d ago');
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  void _openOwnerReplyDialog(BuildContext context) {
    final replyCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('ভাড়াটিয়ার রিভিউতে জবাব দিন', 'Reply to Tenant Review')),
        content: TextField(
          controller: replyCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: ctx.tr('আপনার জবাব লিখুন...', 'Write your reply...'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = replyCtrl.text.trim();
              if (text.isEmpty) return;
              final user = context.read<AuthRepository>().currentUser;
              if (user == null) return;
              await context.read<ReviewRepository>().replyToReview(
                    reviewId: review.id,
                    ownerUserId: user.id,
                    ownerName: user.displayName ?? ctx.trRead('বাড়ির মালিক', 'Property Owner'),
                    replyText: text,
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(ctx.tr('পাঠান', 'Send')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initial = review.authorDisplayName.isNotEmpty
        ? review.authorDisplayName[0].toUpperCase()
        : 'ভ';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primaryLight,
            backgroundImage: AppImageHelper.provider(review.authorAvatarUrl),
            child: AppImageHelper.provider(review.authorAvatarUrl) == null
                ? Text(
                    initial,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      fontSize: 14,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Facebook-like comment bubble
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name + Verified badge
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            review.authorDisplayName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 12,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  review.isFormerTenant
                                      ? context.tr('প্রাক্তন ভাড়াটিয়া', 'Former Tenant')
                                      : context.tr('যাচাইকৃত ভাড়াটিয়া', 'Verified Tenant'),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Compact star rating breakdown
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          _ratingChip(context.tr('মালিক', 'Owner'), review.landlordRating),
                          _ratingChip(context.tr('বাসা', 'Home'), review.propertyRating),
                          _ratingChip(context.tr('এলাকা', 'Area'), review.neighborhoodRating),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Review comment text
                      Text(
                        review.writtenReview,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                          height: 1.4,
                        ),
                      ),

                      if (review.photoUrls.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 64,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: review.photoUrls.map((url) {
                              return Container(
                                width: 64,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  image: DecorationImage(
                                    image: NetworkImage(url),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Meta line under comment bubble (time, duration, owner reply trigger)
                Padding(
                  padding: const EdgeInsets.only(left: 10, top: 4),
                  child: Wrap(
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        _formatDate(context, review.createdAt),
                        style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                      ),
                      Text(
                        context.tr('থেকেছেন: ${review.tenancyDurationMonths} মাস', 'Stayed: ${review.tenancyDurationMonths} mo'),
                        style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                      ),
                      if (canMessageReviewer)
                        InkWell(
                          onTap: () => _startTenantChat(context),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.chat_outlined, size: 13, color: AppColors.primary),
                              const SizedBox(width: 3),
                              Text(
                                context.tr('বার্তা দিন', 'Message'),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (canOwnerReply)
                        InkWell(
                          onTap: () => _openOwnerReplyDialog(context),
                          child: Text(
                            context.tr('জবাব দিন', 'Reply'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Owner reply threaded underneath like a Facebook reply
                if (review.ownerReply != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(12),
                      border: const Border(
                        left: BorderSide(color: AppColors.primary, width: 3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('${review.ownerReply!.ownerName} (মালিক)', '${review.ownerReply!.ownerName} (Owner)'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          review.ownerReply!.replyText,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ratingChip(String label, double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
        const SizedBox(width: 2),
        Text(
          '$label ${rating.toStringAsFixed(1)}',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
