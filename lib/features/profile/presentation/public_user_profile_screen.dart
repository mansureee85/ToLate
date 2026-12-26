import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/validation/phone_validator.dart';
import '../../../data/models/tenant_residence_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/community_members_repository.dart';
import '../../../data/repositories/interaction_repository.dart';
import '../../../data/repositories/property_repository.dart';
import '../../../data/repositories/tenant_residence_repository.dart';
import '../../feed/presentation/widgets/property_feed_card.dart';

/// Public Profile Screen allowing any ToLate member to view another member's
/// ID, roles, verified badges, public/friends residence info, listings, and start a chat.
class PublicUserProfileScreen extends StatefulWidget {
  final String userId;

  const PublicUserProfileScreen({super.key, required this.userId});

  @override
  State<PublicUserProfileScreen> createState() => _PublicUserProfileScreenState();
}

class _PublicUserProfileScreenState extends State<PublicUserProfileScreen> {
  UserModel? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<CommunityMembersRepository>();
    final fetched = await repo.fetchUserProfile(widget.userId);
    if (mounted) {
      setState(() {
        _profile = fetched;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthRepository>().currentUser;
    final propertyRepo = context.watch<PropertyRepository>();
    final residenceRepo = context.watch<TenantResidenceRepository>();
    final interactionRepo = context.watch<InteractionRepository>();

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('সদস্য প্রোফাইল', 'Member Profile'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final user = _profile;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('সদস্য প্রোফাইল', 'Member Profile'))),
        body: Center(
          child: Text(
            context.tr('এই ইউজারের প্রোফাইল পাওয়া যায়নি।', 'User profile not found.'),
            style: AppTextStyles.bodyMedium,
          ),
        ),
      );
    }

    final isSelf = currentUser != null && currentUser.id == user.id;
    final listings = propertyRepo.getListingsForOwner(user.id);
    final residence = residenceRepo.getResidenceForTenant(user.id);
    final isConnected = currentUser != null &&
        interactionRepo.getConversationsForUser(currentUser.id).any(
              (c) => c.participantUserIds.contains(user.id),
            );

    final canViewResidence = residence != null &&
        (isSelf ||
            residence.privacy == ResidencePrivacy.public ||
            (residence.privacy == ResidencePrivacy.friends && isConnected));

    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: context.cardBg,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        height: 155 + topPad,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          image: AppImageHelper.provider(user.coverPhotoUrl) != null
                              ? DecorationImage(
                                  image: AppImageHelper.provider(user.coverPhotoUrl)!,
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                      ),
                      Positioned(
                        top: topPad + 8,
                        left: 12,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.45),
                          shape: const CircleBorder(),
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -42,
                        left: 18,
                        child: Container(
                          padding: const EdgeInsets.all(3.5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 40,
                            backgroundColor: AppColors.primary,
                            backgroundImage: AppImageHelper.provider(user.profilePhotoUrl),
                            child: AppImageHelper.provider(user.profilePhotoUrl) == null
                                ? Text(
                                    ((user.displayName ?? '').trim().isNotEmpty
                                            ? user.displayName!.trim()[0]
                                            : 'U')
                                        .toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 30,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 50),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Text(
                              user.displayName ?? 'ব্যবহারকারী',
                              style: AppTextStyles.headingMedium.copyWith(fontWeight: FontWeight.w800),
                            ),
                            if (user.isPhoneVerified || user.isNidVerified)
                              const Icon(Icons.verified_rounded, size: 19, color: AppColors.verifiedBadge),
                            ...user.roles.map(
                              (role) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  role.labelBn,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (user.privacySettings.showPhoneNumber &&
                            user.phoneNumber != null &&
                            user.phoneNumber!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.phone_outlined, size: 15, color: AppColors.textSecondary),
                              const SizedBox(width: 5),
                              Text(
                                PhoneValidator.formatForDisplay(user.phoneNumber),
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                          ),
                        ],
                        if (user.bio != null && user.bio!.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(user.bio!, style: AppTextStyles.bodyMedium),
                        ],
                        if (!isSelf) ...[
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(vertical: 11),
                              ),
                              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                              label: Text(
                                context.tr('মেসেজ পাঠান (সরাসরি চ্যাট)', 'Send Message'),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              onPressed: () async {
                                if (currentUser == null) {
                                  context.push(RouteNames.loginPhone);
                                  return;
                                }
                                final conv = await interactionRepo.startOrGetDirectConversation(
                                  currentUserId: currentUser.id,
                                  currentUserName: currentUser.displayName ?? 'ব্যবহারকারী',
                                  otherUserId: user.id,
                                  otherUserName: user.displayName ?? 'সদস্য',
                                  listingId: '',
                                  listingTitle: '',
                                  isTenantToTenant: true,
                                );
                                if (context.mounted) {
                                  context.push('/chat/${conv.id}');
                                }
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Current Residence Card (Respects Public / Friends / Private)
                  if (residence != null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.borderCol),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.primaryLight,
                            child: Icon(
                              canViewResidence ? Icons.home_outlined : Icons.lock_outline_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      context.tr('বর্তমান বাসা', 'Current Residence'),
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                    ),
                                    if (residence.isOwnerVerified) ...[
                                      const SizedBox(width: 6),
                                      const Icon(Icons.verified_rounded, size: 15, color: AppColors.verifiedBadge),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  canViewResidence
                                      ? residence.shortSummary
                                      : context.tr(
                                          'প্রাইভেসি সেটিংস অনুযায়ী গোপন রাখা হয়েছে',
                                          'Hidden according to privacy settings',
                                        ),
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Member's Published Listings
                  Text(
                    context.tr('বিজ্ঞাপনসমূহ (${listings.length})', 'Listings (${listings.length})'),
                    style: AppTextStyles.headingSmall,
                  ),
                  const SizedBox(height: 10),
                  if (listings.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: context.cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.borderCol),
                      ),
                      child: Text(
                        context.tr('এই সদস্যের এখনো কোনো বিজ্ঞাপন নেই।', 'No listings posted yet.'),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    ...listings.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: PropertyFeedCard(
                          listing: item,
                          isFavorite: propertyRepo.isFavorite(item.id),
                          onFavoriteToggle: () => propertyRepo.toggleFavorite(item.id),
                          onTap: () => context.push('/property/${item.id}'),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
