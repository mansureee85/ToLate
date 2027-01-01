import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/media/media_picker.dart';
import '../../../core/services/profile_media_service.dart';
import '../../../core/validation/phone_validator.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/image_cropper_screen.dart';
import '../../../data/models/property_listing_model.dart';
import '../../../data/models/review_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/property_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/tenant_residence_repository.dart';
import '../../feed/presentation/widgets/property_feed_card.dart';
import 'nid_verification_sheet.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final MediaPicker _mediaPicker = getPlatformMediaPicker();
  bool _isUploadingPhoto = false;

  void _showDirectPhotoSheet({required bool isCover}) {
    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return;
    final hasExisting = isCover
        ? (user.coverPhotoUrl != null && user.coverPhotoUrl!.isNotEmpty)
        : (user.profilePhotoUrl != null && user.profilePhotoUrl!.isNotEmpty);

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Text(
                isCover
                    ? ctx.tr('কভার ফটো পরিবর্তন করুন', 'Change Cover Photo')
                    : ctx.tr('প্রোফাইল ছবি পরিবর্তন করুন', 'Change Profile Photo'),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
              title: Text(ctx.tr('ক্যামেরা দিয়ে ছবি তুলুন', 'Take Photo with Camera')),
              onTap: () {
                Navigator.pop(ctx);
                _pickCropAndUpload(source: MediaSourceType.camera, isCover: isCover);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
              title: Text(ctx.tr('গ্যালারি থেকে বাছুন', 'Choose from Gallery')),
              onTap: () {
                Navigator.pop(ctx);
                _pickCropAndUpload(source: MediaSourceType.gallery, isCover: isCover);
              },
            ),
            if (hasExisting)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                title: Text(
                  ctx.tr('ছবি মুছে ফেলুন', 'Remove Photo'),
                  style: const TextStyle(color: AppColors.error),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  setState(() => _isUploadingPhoto = true);
                  try {
                    await context.read<AuthRepository>().updateProfile(
                          clearProfilePhoto: !isCover,
                          clearCoverPhoto: isCover,
                        );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(context.trRead('ছবি মুছে ফেলা হয়েছে।', 'Photo removed.')),
                        ),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isUploadingPhoto = false);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCropAndUpload({
    required MediaSourceType source,
    required bool isCover,
  }) async {
    final authRepo = context.read<AuthRepository>();
    final user = authRepo.currentUser;
    if (user == null) return;

    try {
      final picked = await _mediaPicker.pickImage(
        source: source,
        maxWidth: isCover ? 1400 : 1000,
        maxHeight: isCover ? 1000 : 1000,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final cropped = await ImageCropperScreen.crop(
        context,
        imageBytes: picked.bytes,
        aspectRatio: isCover ? 16 / 9 : 1.0,
        isCircle: !isCover,
        title: isCover
            ? context.trRead('কভার ফটো ক্রপ করুন', 'Crop Cover Photo')
            : context.trRead('প্রোফাইল ছবি ক্রপ করুন', 'Crop Profile Photo'),
      );
      if (cropped == null || !mounted) return;

      setState(() => _isUploadingPhoto = true);
      final uploadedUrl = isCover
          ? await ProfileMediaService.uploadCoverPhoto(
              userId: user.id,
              bytes: cropped,
              mimeType: 'image/png',
            )
          : await ProfileMediaService.uploadProfilePhoto(
              userId: user.id,
              bytes: cropped,
              mimeType: 'image/png',
            );

      await authRepo.updateProfile(
        profilePhotoUrl: isCover ? null : uploadedUrl,
        coverPhotoUrl: isCover ? uploadedUrl : null,
      );
      await ProfileMediaService.updateFirestoreUserPhotos(
        userId: user.id,
        profilePhotoUrl: isCover ? user.profilePhotoUrl : uploadedUrl,
        coverPhotoUrl: isCover ? uploadedUrl : user.coverPhotoUrl,
        updateProfile: !isCover,
        updateCover: isCover,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isCover
                  ? context.trRead('কভার ফটো সফলভাবে আপডেট হয়েছে!', 'Cover photo updated!')
                  : context.trRead('প্রোফাইল ছবি সফলভাবে আপডেট হয়েছে!', 'Profile photo updated!'),
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authRepo = context.watch<AuthRepository>();
    final propertyRepo = context.watch<PropertyRepository>();
    final reviewRepo = context.watch<ReviewRepository>();
    final user = authRepo.currentUser;

    if (user == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.primaryLight,
                    child: Icon(Icons.person_outline_rounded, size: 42, color: AppColors.primary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.tr('আপনার অ্যাকাউন্টে লগইন করা নেই', 'You are not signed in'),
                    style: AppTextStyles.headingSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'বিজ্ঞাপন পোস্ট, চ্যাট ও হিসাব ব্যবস্থাপনার জন্য সাইন ইন করুন।',
                      'Sign in to post listings, chat, and manage your account.',
                    ),
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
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
        ),
      );
    }

    final myListings = propertyRepo.getListingsForOwner(user.id);
    final savedCount = propertyRepo.favoriteListings.length;
    final myReviews = reviewRepo.getReviewsByUser(user.id);
    final currentResidence = context.watch<TenantResidenceRepository>().getResidenceForTenant(user.id);
    final isOwnerRole = user.roles.contains(UserRole.owner) ||
        user.roles.contains(UserRole.landlord) ||
        user.roles.contains(UserRole.agent);
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Modern Edge-to-Edge Cover Photo + Floating Edit/Settings Icons
            Container(
              color: context.cardBg,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      GestureDetector(
                        onTap: _isUploadingPhoto ? null : () => _showDirectPhotoSheet(isCover: true),
                        child: Container(
                          height: 165 + topPad,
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
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.32),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.12),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Floating Top-Right Action Circles (Edit & Settings)
                      Positioned(
                        top: topPad + 10,
                        right: 14,
                        child: Row(
                          children: [
                            _CoverCircleButton(
                              icon: Icons.edit_outlined,
                              tooltip: context.tr('প্রোফাইল এডিট', 'Edit Profile'),
                              onTap: () => context.push(RouteNames.editProfile),
                            ),
                            const SizedBox(width: 8),
                            _CoverCircleButton(
                              icon: Icons.settings_outlined,
                              tooltip: context.tr('সেটিংস', 'Settings'),
                              onTap: () => context.push(RouteNames.settings),
                            ),
                          ],
                        ),
                      ),
                      // Overlapping Avatar with Quick Edit Camera Badge
                      Positioned(
                        bottom: -44,
                        left: 18,
                        child: GestureDetector(
                          onTap: _isUploadingPhoto ? null : () => _showDirectPhotoSheet(isCover: false),
                          child: Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3.5),
                                decoration: BoxDecoration(
                                  color: context.cardBg,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.12),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: 42,
                                  backgroundColor: AppColors.primary,
                                  backgroundImage: AppImageHelper.provider(user.profilePhotoUrl),
                                  child: AppImageHelper.provider(user.profilePhotoUrl) == null
                                      ? Text(
                                          user.displayName != null && user.displayName!.isNotEmpty
                                              ? user.displayName![0].toUpperCase()
                                              : 'U',
                                          style: const TextStyle(
                                            fontSize: 32,
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                              Positioned(
                                bottom: 2,
                                right: 2,
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                  child: const Icon(Icons.camera_alt_rounded, size: 13, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 52),

                  // Identity Header (Name + Verified Badge + Role Pill + Contact)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Text(
                              user.displayName ?? context.tr('ব্যবহারকারী', 'User'),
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
                        const SizedBox(height: 4),
                        if (user.email != null && user.email!.isNotEmpty)
                          Row(
                            children: [
                              const Icon(Icons.email_outlined, size: 14, color: AppColors.textSecondary),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  user.email!,
                                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        if (user.privacySettings.showPhoneNumber &&
                            user.phoneNumber != null &&
                            user.phoneNumber!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Row(
                              children: [
                                const Icon(Icons.phone_outlined, size: 14, color: AppColors.textSecondary),
                                const SizedBox(width: 5),
                                Text(
                                  PhoneValidator.formatForDisplay(user.phoneNumber),
                                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        if (user.bio != null && user.bio!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(user.bio!, style: AppTextStyles.bodyMedium),
                        ],
                        if (user.isPhoneVerified || user.isNidVerified) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (user.isPhoneVerified)
                                _VerifiedMiniTag(
                                  icon: Icons.phone_android_rounded,
                                  label: context.tr('ফোন OTP যাচাইকৃত', 'Phone Verified'),
                                  color: AppColors.primary,
                                ),
                              if (user.isNidVerified)
                                _VerifiedMiniTag(
                                  icon: Icons.verified_user_rounded,
                                  label: user.nidLast4Digits != null
                                      ? 'NID যাচাইকৃত (****${user.nidLast4Digits})'
                                      : context.tr('NID যাচাইকৃত', 'NID Verified'),
                                  color: AppColors.verifiedBadge,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Interactive Live 3-Column Stats Bar (Listings | Saved | Reviews)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: context.subtleBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.borderCol),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ProfileStatTile(
                            count: myListings.length,
                            label: context.tr('বিজ্ঞাপন', 'Listings'),
                            icon: Icons.home_work_outlined,
                            onTap: () => _openMyListingsSheet(context, myListings),
                          ),
                        ),
                        Container(width: 1, height: 32, color: context.borderCol),
                        Expanded(
                          child: _ProfileStatTile(
                            count: savedCount,
                            label: context.tr('সংরক্ষিত', 'Saved'),
                            icon: Icons.favorite_border_rounded,
                            onTap: () => context.push(RouteNames.saved),
                          ),
                        ),
                        Container(width: 1, height: 32, color: context.borderCol),
                        Expanded(
                          child: _ProfileStatTile(
                            count: myReviews.length,
                            label: context.tr('রিভিউ', 'Reviews'),
                            icon: Icons.star_outline_rounded,
                            onTap: () => _openMyReviewsSheet(context, myReviews),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Actionable Verification Card (only when Phone OTP or NID is pending)
                  if (!user.isPhoneVerified || !user.isNidVerified) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: context.isDark
                            ? const LinearGradient(
                                colors: [Color(0xFF132A2E), Color(0xFF172538)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : const LinearGradient(
                                colors: [Color(0xFFECFDF5), Color(0xFFF0F9FF)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.verified_user_rounded, color: AppColors.primary, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.tr('অ্যাকাউন্ট ভেরিফাই করুন', 'Verify Your Account'),
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.tr(
                              'ফোন OTP ও NID যাচাই করলে আপনার প্রোফাইলে ব্লু ভেরিফায়েড ব্যাজ যুক্ত হবে।',
                              'Verify your Phone OTP and NID to unlock your trusted blue badge.',
                            ),
                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              if (!user.isPhoneVerified)
                                Expanded(
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    icon: const Icon(Icons.sms_outlined, size: 16),
                                    label: Text(
                                      context.tr('ফোন OTP', 'Phone OTP'),
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                                    ),
                                    onPressed: () => context.push(RouteNames.verifyPhone),
                                  ),
                                ),
                              if (!user.isPhoneVerified && !user.isNidVerified)
                                const SizedBox(width: 8),
                              if (!user.isNidVerified)
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: context.cardBg,
                                      foregroundColor: AppColors.verifiedBadge,
                                      side: const BorderSide(color: AppColors.verifiedBadge),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    icon: const Icon(Icons.badge_outlined, size: 16),
                                    label: Text(
                                      context.tr('NID যাচাই', 'Verify NID'),
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                                    ),
                                    onPressed: () => NidVerificationSheet.show(context),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Admin shortcut card (only for authorized admins)
                  if (user.isAdmin) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.isDark
                            ? Colors.amber.withValues(alpha: 0.14)
                            : Colors.amber.shade50,
                        border: Border.all(color: Colors.amber.shade400),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.admin_panel_settings, color: Colors.amber, size: 26),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'এডমিন অধিকার সক্রিয় (${user.adminRole?.title})',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                const Text('মডারেশন ও ম্যানেজমেন্ট কন্ট্রোল', style: TextStyle(fontSize: 11)),
                              ],
                            ),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                            onPressed: () => context.go(RouteNames.adminDashboard),
                            child: const Text('ড্যাশবোর্ড', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Group 1: My Rental & Properties
                  _SectionLabel(context.tr('আমার বাসা ও ভাড়া', 'MY RENTAL & PROPERTIES')),
                  _MenuCard(
                    children: [
                      _ProfileMenuItem(
                        icon: currentResidence?.isOwnerVerified == true
                            ? Icons.verified_rounded
                            : Icons.home_outlined,
                        iconColor: currentResidence?.isOwnerVerified == true
                            ? AppColors.verifiedBadge
                            : AppColors.primary,
                        title: context.tr('আমার বর্তমান বাসা', 'My Current Residence'),
                        subtitle: currentResidence != null
                            ? '${currentResidence.shortSummary} • ${currentResidence.privacy.shortLabelBn}${currentResidence.isOwnerVerified ? ' • যাচাইকৃত' : ''}'
                            : context.tr('বর্তমান বাসার ঠিকানা, মালিক ও প্রাইভেসি যোগ করুন', 'Add current residence, landlord & privacy'),
                        onTap: () => context.push(RouteNames.currentResidence),
                      ),
                      if (isOwnerRole)
                        _ProfileMenuItem(
                          icon: Icons.apartment_rounded,
                          iconColor: AppColors.primary,
                          title: context.tr('আমার ভবন / মেস', 'My Buildings / Mess'),
                          subtitle: context.tr('ভবন, ফ্লোর ও ইউনিট ম্যানেজ করুন', 'Manage buildings, floors & units'),
                          onTap: () => context.push(RouteNames.myBuildings),
                        ),
                      _ProfileMenuItem(
                        icon: Icons.home_work_outlined,
                        iconColor: const Color(0xFF0284C7),
                        title: context.tr('আমার বিজ্ঞাপনসমূহ', 'My Listings'),
                        subtitle: context.tr('আপনার পোস্ট করা বাসা ও ফ্ল্যাট দেখুন বা এডিট করুন', 'View or edit your posted listings'),
                        badgeCount: myListings.length,
                        onTap: () => _openMyListingsSheet(context, myListings),
                      ),
                      _ProfileMenuItem(
                        icon: Icons.receipt_long_rounded,
                        iconColor: const Color(0xFF059669),
                        title: context.tr('মাসিক ভাড়া ও রসিদ', 'Rent & Receipts'),
                        subtitle: context.tr('মাসিক ভাড়ার হিসাব ও পেমেন্ট রসিদ', 'Monthly rent ledger & payment receipts'),
                        onTap: () => context.push(RouteNames.rentLedger),
                      ),
                      _ProfileMenuItem(
                        icon: Icons.gavel_rounded,
                        iconColor: const Color(0xFF7C3AED),
                        title: context.tr('ভাড়া চুক্তিপত্র', 'Rent Agreement'),
                        subtitle: context.tr('ডিজিটাল বাড়ি ভাড়া চুক্তিপত্র তৈরি করুন', 'Create & download rental agreement'),
                        onTap: () => context.push(RouteNames.rentAgreement),
                        showDivider: false,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openMyListingsSheet(BuildContext context, List<PropertyListingModel> myListings) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        minChildSize: 0.4,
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.tr('আমার বিজ্ঞাপনসমূহ (${myListings.length})', 'My Listings (${myListings.length})'),
                    style: AppTextStyles.headingSmall,
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(context.tr('নতুন বিজ্ঞাপন', 'New Post'), style: const TextStyle(fontSize: 12)),
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.go(RouteNames.postProperty);
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: myListings.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.home_work_outlined, size: 52, color: AppColors.textMuted),
                            const SizedBox(height: 10),
                            Text(
                              context.tr('এখনো কোনো বিজ্ঞাপন পোস্ট করেননি', 'No listings posted yet'),
                              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.all(14),
                      itemCount: myListings.length,
                      itemBuilder: (_, index) {
                        final item = myListings[index];
                        final propRepo = ctx.watch<PropertyRepository>();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: PropertyFeedCard(
                            listing: item,
                            isFavorite: propRepo.isFavorite(item.id),
                            onFavoriteToggle: () => propRepo.toggleFavorite(item.id),
                            onTap: () {
                              Navigator.pop(ctx);
                              context.push('/property/${item.id}');
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _openMyReviewsSheet(BuildContext context, List<ReviewModel> initialReviews) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Consumer<ReviewRepository>(
        builder: (ctx, reviewRepo, _) {
          final uid = ctx.read<AuthRepository>().currentUser?.id ?? '';
          final reviews = reviewRepo.getReviewsByUser(uid);
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.65,
            maxChildSize: 0.9,
            minChildSize: 0.35,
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
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        context.tr('আমার দেওয়া রিভিউ (${reviews.length})', 'My Reviews (${reviews.length})'),
                        style: AppTextStyles.headingSmall,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: reviews.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.rate_review_outlined, size: 52, color: AppColors.textMuted),
                                const SizedBox(height: 10),
                                Text(
                                  context.tr(
                                    'এখনো কোনো রিভিউ দেননি। যেকোনো ভাড়া বাসায় যাচাইকৃত ভাড়াটিয়া হিসেবে রিভিউ দিলে এখানে দেখতে ও এডিট করতে পারবেন।',
                                    'No reviews yet. Reviews you submit for verified tenancies will appear here to view or edit.',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.all(14),
                          itemCount: reviews.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, index) {
                            final r = reviews[index];
                            final avg = ((r.landlordRating + r.propertyRating + r.neighborhoodRating) / 3);
                            return Card(
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: AppColors.border),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                                        const SizedBox(width: 4),
                                        Text(
                                          avg.toStringAsFixed(1),
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                                          tooltip: context.tr('এডিট', 'Edit'),
                                          onPressed: () => _showEditReviewDialog(ctx, reviewRepo, r),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                                          tooltip: context.tr('মুছুন', 'Delete'),
                                          onPressed: () async {
                                            await reviewRepo.deleteReview(r.id);
                                          },
                                        ),
                                      ],
                                    ),
                                    Text(r.writtenReview, style: AppTextStyles.bodyMedium),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showEditReviewDialog(BuildContext context, ReviewRepository repo, ReviewModel review) {
    final ctrl = TextEditingController(text: review.writtenReview);
    double landlord = review.landlordRating;
    double property = review.propertyRating;
    double area = review.neighborhoodRating;

    showDialog(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setDState) => AlertDialog(
          title: Text(context.tr('রিভিউ এডিট করুন', 'Edit Review')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _RatingSliderRow(
                  label: context.tr('মালিকের ব্যবহার', 'Landlord'),
                  value: landlord,
                  onChanged: (v) => setDState(() => landlord = v),
                ),
                _RatingSliderRow(
                  label: context.tr('বাসার মান', 'Property'),
                  value: property,
                  onChanged: (v) => setDState(() => property = v),
                ),
                _RatingSliderRow(
                  label: context.tr('এলাকার পরিবেশ', 'Area'),
                  value: area,
                  onChanged: (v) => setDState(() => area = v),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ctrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: context.tr('আপনার রিভিউ', 'Your review'),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dCtx),
              child: Text(context.tr('বাতিল', 'Cancel')),
            ),
            FilledButton(
              onPressed: () async {
                if (ctrl.text.trim().length < 10) return;
                await repo.updateReview(
                  reviewId: review.id,
                  landlordRating: landlord,
                  propertyRating: property,
                  neighborhoodRating: area,
                  writtenReview: ctrl.text.trim(),
                );
                if (dCtx.mounted) Navigator.pop(dCtx);
              },
              child: Text(context.tr('সেভ করুন', 'Save')),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverCircleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _CoverCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.42),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

class _VerifiedMiniTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _VerifiedMiniTag({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _ProfileStatTile extends StatelessWidget {
  final int count;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ProfileStatTile({
    required this.count,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final List<Widget> children;
  const _MenuCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderCol),
      ),
      child: Column(children: children),
    );
  }
}

class _ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final int? badgeCount;
  final VoidCallback onTap;
  final bool showDivider;

  const _ProfileMenuItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.badgeCount,
    required this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(fontSize: 11.5, color: context.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (badgeCount != null && badgeCount! > 0)
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, indent: 64),
      ],
    );
  }
}

class _RatingSliderRow extends StatelessWidget {
  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  const _RatingSliderRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        ),
        Expanded(
          child: Slider(
            value: value,
            min: 1,
            max: 5,
            divisions: 4,
            label: value.toStringAsFixed(0),
            onChanged: onChanged,
          ),
        ),
        Text('${value.toInt()}★', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
      ],
    );
  }
}
