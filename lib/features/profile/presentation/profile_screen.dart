import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/settings_preferences_service.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/validation/phone_validator.dart';
import '../../../core/widgets/app_button.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/property_repository.dart';
import '../../feed/presentation/widgets/property_feed_card.dart';
import 'nid_verification_sheet.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authRepo = context.watch<AuthRepository>();
    final propertyRepo = context.watch<PropertyRepository>();
    final user = authRepo.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('প্রোফাইল', 'Profile'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.account_circle_outlined, size: 72, color: AppColors.textMuted),
                const SizedBox(height: 16),
                Text(
                  context.tr('আপনার কোনো অ্যাকাউন্ট নেই বা লগইন করা নেই', 'You are not signed in'),
                  style: AppTextStyles.headingSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('বিজ্ঞাপন পোস্ট ও বুকিংয়ের জন্য সাইন ইন করুন।', 'Sign in to post listings and manage bookings.'),
                  style: AppTextStyles.bodyMedium,
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: context.tr('লগইন / সাইন আপ করুন', 'Sign In / Sign Up'),
                  onPressed: () => context.push(RouteNames.loginPhone),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final myListings = propertyRepo.getListingsForOwner(user.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('আমার প্রোফাইল', 'My Profile')),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'সেটিংস ও গোপনীয়তা',
            onPressed: () => context.push(RouteNames.settings),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Cover Photo & Avatar Header
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomLeft,
              children: [
                Container(
                  height: 140,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    image: AppImageHelper.provider(user.coverPhotoUrl) != null
                        ? DecorationImage(
                            image: AppImageHelper.provider(user.coverPhotoUrl)!,
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                ),
                Positioned(
                  bottom: -40,
                  left: 20,
                  child: CircleAvatar(
                    radius: 46,
                    backgroundColor: Colors.white,
                    child: CircleAvatar(
                      radius: 42,
                      backgroundColor: AppColors.primary,
                      backgroundImage: AppImageHelper.provider(user.profilePhotoUrl),
                      child: AppImageHelper.provider(user.profilePhotoUrl) == null
                          ? Text(
                              user.displayName != null && user.displayName!.isNotEmpty
                                  ? user.displayName![0]
                                  : 'U',
                              style: const TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold),
                            )
                          : null,
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 12,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.9),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                    icon: const Icon(Icons.edit, size: 14),
                    label: const Text('এডিট', style: TextStyle(fontSize: 12)),
                    onPressed: () => context.push(RouteNames.editProfile),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 50),

            // Profile info
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(user.displayName ?? 'ব্যবহারকারী', style: AppTextStyles.headingMedium),
                      const SizedBox(width: 8),
                      if (user.isPhoneVerified)
                        const Tooltip(
                          message: 'ফোন নম্বর ভেরিফাইড',
                          child: Icon(Icons.verified, size: 18, color: AppColors.verifiedBadge),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (user.email != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2.0),
                      child: Row(
                        children: [
                          const Icon(Icons.email_outlined, size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            user.email!,
                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  if (user.privacySettings.showPhoneNumber && user.phoneNumber != null)
                    Text(
                      PhoneValidator.formatForDisplay(user.phoneNumber),
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                    ),
                  if (user.bio != null) ...[
                    const SizedBox(height: 8),
                    Text(user.bio!, style: AppTextStyles.bodyMedium),
                  ],
                  const SizedBox(height: 12),

                  // Role & Verification Status Chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (user.isPhoneVerified)
                        const Chip(
                          avatar: Icon(Icons.phone_android_rounded, size: 15, color: AppColors.primary),
                          backgroundColor: AppColors.primaryLight,
                          label: Text(
                            'ফোন OTP যাচাইকৃত',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                          ),
                        ),
                      if (user.isNidVerified)
                        Chip(
                          avatar: const Icon(Icons.verified_user_rounded, size: 15, color: AppColors.verifiedBadge),
                          backgroundColor: Colors.blue.shade50,
                          label: Text(
                            user.nidLast4Digits != null
                                ? 'NID যাচাইকৃত (****${user.nidLast4Digits})'
                                : 'NID যাচাইকৃত',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.verifiedBadge),
                          ),
                        ),
                      ...user.roles.map((role) {
                        return Chip(
                          backgroundColor: AppColors.surfaceVariant,
                          label: Text(role.labelBn, style: const TextStyle(fontSize: 11, color: AppColors.textPrimary)),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Admin badge shortcut if authorized
                  if (user.isAdmin)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        border: Border.all(color: Colors.amber.shade400),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.admin_panel_settings, color: Colors.amber, size: 24),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('এডমিন অধিকার সক্রিয় (${user.adminRole?.title})',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                const Text('মডারেশন ও ম্যানেজমেন্ট কন্ট্রোল', style: TextStyle(fontSize: 11)),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                            onPressed: () => context.push(RouteNames.adminDashboard),
                            child: const Text('ড্যাশবোর্ড', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),

                  const Divider(),
                  const SizedBox(height: 8),

                  // Quick Account Tools (Rent Ledger, Inbox, NID Verification)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.apartment_rounded, size: 17, color: AppColors.primary),
                        label: Text(context.tr('আমার ভবন / মেস', 'My Buildings / Mess')),
                        onPressed: () => context.push(RouteNames.myBuildings),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.receipt_long_rounded, size: 17, color: AppColors.primary),
                        label: Text(context.tr('মাসিক ভাড়া ও রসিদ', 'Rent & Receipts')),
                        onPressed: () => context.push(RouteNames.rentLedger),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.gavel_rounded, size: 17, color: AppColors.primary),
                        label: Text(context.tr('ভাড়া চুক্তিপত্র', 'Rent Agreement')),
                        onPressed: () => context.push(RouteNames.rentAgreement),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.compare_arrows_rounded, size: 17, color: AppColors.primary),
                        label: Text(context.tr('বাসা তুলনা', 'Compare Flats')),
                        onPressed: () => context.push(RouteNames.compareProperties),
                      ),
                      Builder(
                        builder: (ctx) {
                          bool isMess = false;
                          try {
                            isMess = ctx.watch<SettingsPreferencesService>().isMessMode;
                          } catch (_) {}
                          return ActionChip(
                            avatar: Icon(
                              isMess
                                  ? Icons.restaurant_menu_rounded
                                  : Icons.account_balance_wallet_outlined,
                              size: 17,
                              color: AppColors.primary,
                            ),
                            label: Text(
                              isMess
                                  ? ctx.tr('মোড: মেস মিল হিসাব (বদলান)', 'Mode: Mess Meal (Switch)')
                                  : ctx.tr('মোড: পারিবারিক খরচ (বদলান)', 'Mode: Family Expense (Switch)'),
                            ),
                            onPressed: () async {
                              try {
                                await ctx.read<SettingsPreferencesService>().setMessMode(!isMess);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        !isMess
                                            ? ctx.trRead(
                                                'মেস/হোস্টেল মোড চালু হয়েছে — নিচের বারে "মিল হিসাব" দেখাবে',
                                                'Mess/Hostel mode active — bottom bar now shows "Mess Meal"',
                                              )
                                            : ctx.trRead(
                                                'পারিবারিক মোড চালু হয়েছে — নিচের বারে "খরচ হিসাব" দেখাবে',
                                                'Family mode active — bottom bar now shows "Expenses"',
                                              ),
                                      ),
                                    ),
                                  );
                                }
                              } catch (_) {}
                            },
                          );
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.school_outlined, size: 17, color: AppColors.primary),
                        label: Text(context.tr('কিন্ডারগার্টেন আলোচনা', 'Kindergartens')),
                        onPressed: () => context.push(RouteNames.kindergartenHub),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.wifi_rounded, size: 17, color: AppColors.primary),
                        label: Text(context.tr('WiFi / ISP সার্ভিস', 'WiFi / ISP Hub')),
                        onPressed: () => context.push(RouteNames.wifiIspHub),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.forum_outlined, size: 17, color: AppColors.primary),
                        label: Text(context.tr('মেসেজ ইনবক্স', 'Inbox')),
                        onPressed: () => context.push(RouteNames.inbox),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.card_giftcard_rounded, size: 17, color: AppColors.accent),
                        label: Text(context.tr('রেফার ও ফ্রি বুস্ট', 'Refer & Free Boost')),
                        onPressed: () => context.push(RouteNames.referral),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.local_shipping_outlined, size: 17, color: AppColors.primary),
                        label: Text(context.tr('বাসা বদল সার্ভিস', 'Shifting Services')),
                        onPressed: () => context.push(RouteNames.shiftingServices),
                      ),
                      if (!user.isPhoneVerified)
                        ActionChip(
                          avatar: const Icon(Icons.sms_outlined, size: 17, color: AppColors.primary),
                          label: Text(context.tr('ফোন OTP ভেরিফাই করুন', 'Verify Phone OTP')),
                          onPressed: () => context.push(RouteNames.verifyPhone),
                        ),
                      if (!user.isNidVerified)
                        ActionChip(
                          avatar: const Icon(Icons.verified_user_outlined, size: 17, color: AppColors.verifiedBadge),
                          label: Text(context.tr('NID ভেরিফিকেশন', 'Verify NID')),
                          onPressed: () => NidVerificationSheet.show(context),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // User's listings
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('আমার বিজ্ঞাপনসমূহ (${myListings.length})', style: AppTextStyles.headingSmall),
                      TextButton.icon(
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('নতুন বিজ্ঞাপন'),
                        onPressed: () => context.push(RouteNames.postProperty),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (myListings.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Text(
                          'আপনি এখনও কোনো প্রপার্টি বিজ্ঞাপন পোস্ট করেননি।',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    ...myListings.map((listing) => PropertyFeedCard(
                          listing: listing,
                          isFavorite: propertyRepo.isFavorite(listing.id),
                          onFavoriteToggle: () => propertyRepo.toggleFavorite(listing.id),
                          onTap: () => context.push('/property/${listing.id}'),
                        )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

