import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/services/contact_share_helper.dart';
import '../../../core/services/maps_link_helper.dart';
import '../../../core/validation/money_validator.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/models/property_listing_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/interaction_repository.dart';
import '../../../data/repositories/property_repository.dart';
import '../../../data/repositories/referral_repository.dart';
import '../../../data/repositories/social_post_repository.dart';
import '../../feed/presentation/widgets/post_comments_sheet.dart';
import '../../moderation/presentation/report_dialog.dart';
import '../../reviews/presentation/listing_reviews_sheet.dart';
import '../../reviews/presentation/reviews_list_view.dart';
import 'widgets/tolet_poster_sheet.dart';

class PropertyDetailsScreen extends StatefulWidget {
  final String listingId;

  const PropertyDetailsScreen({
    super.key,
    required this.listingId,
  });

  @override
  State<PropertyDetailsScreen> createState() => _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState extends State<PropertyDetailsScreen> {
  int _currentPhotoIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PropertyRepository>().incrementViewCount(widget.listingId);
        final uid = context.read<AuthRepository>().currentUser?.id;
        context.read<SocialPostRepository>().recordView(widget.listingId, uid);
      }
    });
  }

  void _openFullScreenGallery(List<String> photos, int initialIndex) {
    final pageCtrl = PageController(initialPage: initialIndex);
    int activeIndex = initialIndex;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.94),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(
            children: [
              PageView.builder(
                controller: pageCtrl,
                itemCount: photos.length,
                onPageChanged: (i) => setModalState(() => activeIndex = i),
                itemBuilder: (_, i) {
                  final imgProvider = AppImageHelper.provider(photos[i]);
                  if (imgProvider == null) return const SizedBox.shrink();
                  return InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Center(
                      child: Image(
                        image: imgProvider,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white54,
                          size: 48,
                        ),
                      ),
                    ),
                  );
                },
              ),
              Positioned(
                top: 12,
                right: 12,
                child: SafeArea(
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
              ),
              if (photos.length > 1)
                Positioned(
                  bottom: 24,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${activeIndex + 1} / ${photos.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _startDirectChatWithOwner(PropertyListingModel listing) async {
    final authRepo = context.read<AuthRepository>();
    if (!authRepo.isAuthenticated) {
      context.push(RouteNames.loginPhone);
      return;
    }
    final user = authRepo.currentUser!;
    if (user.id == listing.ownerUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.trRead(
            'এটি আপনার নিজের বিজ্ঞাপন।',
            'This is your own listing.',
          )),
        ),
      );
      return;
    }
    try {
      final conv = await context.read<InteractionRepository>().startOrGetDirectConversation(
            currentUserId: user.id,
            currentUserName: user.displayName ?? context.trRead('ব্যবহারকারী', 'User'),
            otherUserId: listing.ownerUserId,
            otherUserName: (listing.ownerDisplayName?.trim().isNotEmpty == true)
                ? listing.ownerDisplayName!.trim()
                : context.trRead('বাড়ির মালিক', 'Property Owner'),
            listingId: listing.id,
            listingTitle: listing.title,
            isTenantToTenant: false,
          );
      if (mounted) {
        context.push('/chat/${conv.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  void _openEditListingDialog(PropertyListingModel listing) {
    final titleCtrl = TextEditingController(text: listing.title);
    final priceCtrl = TextEditingController(text: listing.price.toStringAsFixed(0));
    final descCtrl = TextEditingController(text: listing.description);
    final phoneCtrl = TextEditingController(text: listing.contactPhone ?? '');
    bool isNegotiable = listing.isPriceNegotiable;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(ctx.tr('বিজ্ঞাপন এডিট করুন', 'Edit Listing')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: ctx.tr('শিরোনাম', 'Title'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: ctx.tr('ভাড়া / মূল্য (৳)', 'Rent / Price (৳)'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: ctx.tr('যোগাযোগের নম্বর', 'Contact Phone'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: ctx.tr('বিস্তারিত বিবরণ', 'Description'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isNegotiable,
                  onChanged: (v) => setDialogState(() => isNegotiable = v ?? false),
                  title: Text(ctx.tr('আলোচনা সাপেক্ষ', 'Negotiable')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('বাতিল', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                final parsedPrice = double.tryParse(priceCtrl.text.trim());
                if (titleCtrl.text.trim().isEmpty || parsedPrice == null || parsedPrice <= 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text(ctx.trRead(
                        'সঠিক শিরোনাম ও মূল্য লিখুন।',
                        'Please enter a valid title and price.',
                      )),
                    ),
                  );
                  return;
                }
                await context.read<PropertyRepository>().updateListing(
                      listingId: listing.id,
                      title: titleCtrl.text.trim(),
                      price: parsedPrice,
                      description: descCtrl.text.trim(),
                      contactPhone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                      isPriceNegotiable: isNegotiable,
                    );
                if (mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(context.trRead(
                        'বিজ্ঞাপন সফলভাবে আপডেট হয়েছে!',
                        'Listing updated successfully!',
                      )),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              },
              child: Text(ctx.tr('সংরক্ষণ করুন', 'Save')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteListing(PropertyListingModel listing) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('বিজ্ঞাপন মুছে ফেলবেন?', 'Delete Listing?')),
        content: Text(
          ctx.tr(
            '"${listing.title}" বিজ্ঞাপনটি স্থায়ীভাবে মুছে ফেলা হবে।',
            '"${listing.title}" will be permanently deleted.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('মুছে ফেলুন', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<PropertyRepository>().deleteListing(listing.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead(
              'বিজ্ঞাপনটি মুছে ফেলা হয়েছে।',
              'Listing deleted.',
            )),
          ),
        );
        context.pop();
      }
    }
  }

  void _openInquiryDialog(PropertyListingModel listing) {
    final authRepo = context.read<AuthRepository>();
    if (!authRepo.isAuthenticated) {
      context.push(RouteNames.loginPhone);
      return;
    }

    final isEn = context.isEnglishRead;
    final messageCtrl = TextEditingController(
      text: isEn
          ? 'Assalamu Alaikum, I am interested in learning more about this property.'
          : 'আসসালামু আলাইকুম, আমি এই প্রপার্টি সম্পর্কে বিস্তারিত জানতে আগ্রহী।',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('মালিককে বার্তা পাঠান', 'Message Owner')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: messageCtrl,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: ctx.tr('আপনার প্রশ্ন বা বার্তা লিখুন...', 'Write your question or message...'),
                suffixIcon: ctx.read<AiConfigService>().isVoiceEnabled
                    ? IconButton(
                        icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                        onPressed: () async {
                          final text = await VoiceInputSheet.dictateText(
                            ctx,
                            title: ctx.trRead('বার্তা মুখে বলুন', 'Speak Message'),
                            exampleHint: ctx.trRead('মালিককে যা জিজ্ঞাসা করতে চান বলুন', 'Speak your inquiry'),
                            fieldHint: 'Property inquiry message',
                          );
                          if (text != null && text.isNotEmpty) {
                            messageCtrl.text = text;
                          }
                        },
                      )
                    : null,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              final user = authRepo.currentUser!;
              await context.read<InteractionRepository>().sendInquiry(
                    listingId: listing.id,
                    listingTitle: listing.title,
                    senderUserId: user.id,
                    senderName: user.displayName ?? (isEn ? 'User' : 'ব্যবহারকারী'),
                    recipientOwnerUserId: listing.ownerUserId,
                    messageText: messageCtrl.text.trim(),
                  );
              if (mounted) {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.trRead(
                      'আপনার অনুসন্ধান বার্তা সফলভাবে পাঠানো হয়েছে!',
                      'Your inquiry message has been sent!',
                    )),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            child: Text(ctx.tr('পাঠান', 'Send')),
          ),
        ],
      ),
    );
  }

  void _openViewingDialog(PropertyListingModel listing) {
    final authRepo = context.read<AuthRepository>();
    if (!authRepo.isAuthenticated) {
      context.push(RouteNames.loginPhone);
      return;
    }

    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(ctx.tr('সরাসরি পরিদর্শনের অনুরোধ', 'Request Property Viewing')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ctx.tr('আপনি কোন দিন বাসাটি দেখতে চান?', 'Which day would you like to visit?')),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today_rounded, size: 18),
                label: Text(
                  ctx.tr(
                    'তারিখ: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                    'Date: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                  ),
                ),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                  );
                  if (picked != null) {
                    setDialogState(() => selectedDate = picked);
                  }
                },
              ),
              const SizedBox(height: 16),
              AppLabeledField(
                label: ctx.tr('বিশেষ কোনো মন্তব্য (ঐচ্ছিক)', 'Special Note (Optional)'),
                child: TextField(
                  controller: noteCtrl,
                  decoration: AppLabeledField.decoration(
                    hint: ctx.tr('যেমন: বিকেল ৪টার পর আসলে ভালো হয়', 'e.g. Visiting after 4 PM works best'),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(ctx.tr('বাতিল', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                final user = authRepo.currentUser!;
                await context.read<InteractionRepository>().requestViewing(
                      listingId: listing.id,
                      listingTitle: listing.title,
                      tenantUserId: user.id,
                      tenantName: user.displayName ?? ctx.trRead('ভাড়াটিয়া', 'Tenant'),
                      ownerUserId: listing.ownerUserId,
                      proposedDateTime: selectedDate,
                      tenantNote: noteCtrl.text.trim(),
                    );
                if (mounted) {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(context.trRead(
                        'পরিদর্শনের অনুরোধ পাঠানো হয়েছে। মালিক অনুমোদন দিলে নিশ্চিত হবেন।',
                        'Viewing request sent! You will be notified once the owner approves.',
                      )),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              },
              child: Text(ctx.tr('অনুরোধ পাঠান', 'Send Request')),
            ),
          ],
        ),
      ),
    );
  }

  void _showBadgeExplanation(VerificationBadgeType badge) {
    final isEn = context.isEnglishRead;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.verified_rounded, color: AppColors.verifiedBadge),
            const SizedBox(width: 8),
            Expanded(child: Text(isEn ? badge.titleEn : badge.titleBn)),
          ],
        ),
        content: Text(
          isEn
              ? 'Badge type: ${badge.titleEn}\n\n'
                'This badge confirms that this specific part of the listing has been verified by the system. However, it does not guarantee legal ownership or freedom from disputes. Always inspect documents before finalizing.'
              : 'ব্যাজের ধরন: ${badge.titleEn}\n\n'
                'এই ব্যাজটি নিশ্চিত করে যে প্রপার্টির এই নির্দিষ্ট অংশটি সিস্টেম দ্বারা যাচাই করা হয়েছে। তবে কোনো অবস্থাতেই এটি আইনি স্বত্বাধিকার বা জালিয়াতি-মুক্তির শতভাগ গ্যারান্টি প্রদান করে না। চুক্তি সম্পাদনের পূর্বে নিজে যাচাই করুন।',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(ctx.tr('বুঝেছি', 'Got it')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final propertyRepo = context.watch<PropertyRepository>();
    final listing = propertyRepo.getListingById(widget.listingId);

    if (listing == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('প্রপার্টি বিস্তারিত', 'Property Details'))),
        body: AppEmptyState(
          icon: Icons.search_off_rounded,
          title: context.tr('বিজ্ঞাপনটি খুঁজে পাওয়া যায়নি', 'Listing Not Found'),
          message: context.tr(
            'সম্ভবত বিজ্ঞাপনটি মুছে ফেলা হয়েছে বা স্থগিত রয়েছে।',
            'This listing may have been removed or paused.',
          ),
        ),
      );
    }

    final photos = listing.photoUrls;
    final ownerName = (listing.ownerDisplayName != null &&
            listing.ownerDisplayName!.trim().isNotEmpty)
        ? listing.ownerDisplayName!.trim()
        : context.tr('বাড়ির মালিক', 'Property Owner');
    final ownerInitial = ownerName.isNotEmpty ? ownerName[0].toUpperCase() : 'ম';
    final ownerAvatarProvider = AppImageHelper.provider(listing.ownerPhotoUrl);
    final hasMapLocation = (listing.googleMapsUrl != null && listing.googleMapsUrl!.isNotEmpty) ||
        (listing.latitude != null && listing.longitude != null);
    final hasAnySpec = listing.bedrooms > 0 ||
        listing.bathrooms > 0 ||
        listing.balconies > 0 ||
        listing.areaSqFt > 0 ||
        (listing.floorNumber != null && listing.floorNumber! > 0) ||
        (listing.landQuantity != null && listing.landQuantity! > 0);

    return Scaffold(
      appBar: AppBar(
        title: Text(listing.propertyIntent.displayName(isEn)),
        actions: [
          IconButton(
            icon: Icon(
              propertyRepo.isFavorite(listing.id) ? Icons.favorite : Icons.favorite_border,
              color: propertyRepo.isFavorite(listing.id) ? Colors.red : null,
            ),
            tooltip: context.tr('পছন্দের তালিকায় রাখুন', 'Save to Favorites'),
            onPressed: () => propertyRepo.toggleFavorite(listing.id),
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: context.tr('শেয়ার করুন', 'Share'),
            onPressed: () => ContactShareHelper.copyListingShareText(context, listing),
          ),
          IconButton(
            icon: const Icon(Icons.report_problem_outlined),
            tooltip: context.tr('অভিযোগ করুন', 'Report'),
            onPressed: () => ReportDialog.show(
              context,
              targetType: 'listing',
              targetId: listing.id,
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.cardBg,
          border: Border(top: BorderSide(color: context.borderCol)),
        ),
        child: Row(
          children: [
            Expanded(
              child: AppButton(
                label: context.tr('পরিদর্শন অনুরোধ', 'Request Visit'),
                icon: Icons.calendar_month_outlined,
                isOutlined: true,
                onPressed: () => _openViewingDialog(listing),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: context.tr('মালিককে বার্তা', 'Message Owner'),
                icon: Icons.chat_bubble_outline_rounded,
                onPressed: () => _openInquiryDialog(listing),
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo Carousel (ONLY rendered when user actually uploaded photos)
            if (photos.isNotEmpty)
              Stack(
                children: [
                  SizedBox(
                    height: 250,
                    child: PageView.builder(
                      itemCount: photos.length,
                      onPageChanged: (i) => setState(() => _currentPhotoIndex = i),
                      itemBuilder: (ctx, i) {
                        final imgProvider = AppImageHelper.provider(photos[i]);
                        if (imgProvider == null) return const SizedBox.shrink();
                        return GestureDetector(
                          onTap: () => _openFullScreenGallery(photos, i),
                          child: Image(
                            image: imgProvider,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          ),
                        );
                      },
                    ),
                  ),
                  if (photos.length > 1)
                    Positioned(
                      bottom: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_currentPhotoIndex + 1} / ${photos.length}',
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ),
                ],
              ),

            // Main Info
            Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Facebook-style Post Author Row (tappable to view public profile)
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      if (listing.ownerUserId.isNotEmpty) {
                        context.push('/user/${listing.ownerUserId}');
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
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
                                Text(
                                  ownerName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 2,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      context.tr(
                                        'প্রকাশিত: ${listing.createdAt.day}/${listing.createdAt.month}/${listing.createdAt.year}',
                                        'Posted: ${listing.createdAt.day}/${listing.createdAt.month}/${listing.createdAt.year}',
                                      ),
                                      style: AppTextStyles.bodySmall,
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.visibility_outlined, size: 13, color: AppColors.textMuted),
                                        const SizedBox(width: 3),
                                        Text(
                                          '${listing.viewCount}',
                                          style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              listing.propertyIntent.displayName(isEn),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          '${MoneyValidator.formatBdt(listing.price)} ${listing.propertyIntent.isRental ? (isEn ? '/mo' : '/মাস') : ''}',
                          style: AppTextStyles.price.copyWith(fontSize: 24),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (listing.isPriceNegotiable)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.accentLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            context.tr('আলোচনা সাপেক্ষ', 'Negotiable'),
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  Text(listing.title, style: AppTextStyles.headingMedium),
                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 16, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${listing.area}, ${listing.upazilaThana}, ${listing.district}',
                          style: AppTextStyles.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: Text(
                          hasMapLocation
                              ? context.tr('গুগল ম্যাপে সঠিক লোকেশন', 'Exact Location on Map')
                              : context.tr('গুগল ম্যাপে এলাকা দেখুন', 'View Area on Map'),
                        ),
                        onPressed: () => MapsLinkHelper.openGoogleMaps(
                          googleMapsUrl: listing.googleMapsUrl,
                          latitude: listing.latitude,
                          longitude: listing.longitude,
                          fallbackQuery:
                              '${listing.area}, ${listing.upazilaThana}, ${listing.district}, Bangladesh',
                        ),
                      ),
                      if (context.watch<AuthRepository>().currentUser?.id ==
                          listing.ownerUserId)
                        OutlinedButton.icon(
                          icon: const Icon(Icons.auto_awesome_rounded, size: 17, color: AppColors.accent),
                          label: Text(
                            listing.propertyIntent == PropertyIntent.houseWanted
                                ? context.tr('বাসা চাই পোস্টার', 'Create Poster')
                                : context.tr('টু-লেট পোস্টার', 'To-Let Poster'),
                          ),
                          onPressed: () => ToLetPosterSheet.show(context, listing),
                        ),
                      Builder(
                        builder: (context) {
                          SocialPostRepository? socialRepo;
                          String uid = 'guest';
                          String? actorName;
                          try {
                            socialRepo = context.watch<SocialPostRepository>();
                            final cu = context.watch<AuthRepository>().currentUser;
                            uid = cu?.id ?? 'guest';
                            actorName = cu?.displayName;
                          } catch (_) {}
                          final liked = socialRepo?.isLikedBy(listing.id, uid) ?? false;
                          final likeCnt = socialRepo?.getLikeCount(listing.id) ?? 0;
                          final cmtCnt = socialRepo?.getCommentCount(listing.id) ?? 0;
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                icon: Icon(
                                  liked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
                                  size: 17,
                                  color: liked ? AppColors.primary : null,
                                ),
                                label: Text(context.tr('লাইক ($likeCnt)', 'Like ($likeCnt)')),
                                onPressed: () => socialRepo?.toggleLike(
                                  listing.id,
                                  uid,
                                  actorName: actorName,
                                  ownerUserId: listing.ownerUserId,
                                  postTitle: listing.title,
                                ),
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.comment_outlined, size: 17),
                                label: Text(context.tr('কমেন্ট ($cmtCnt)', 'Comment ($cmtCnt)')),
                                onPressed: () => PostCommentsSheet.show(
                                  context,
                                  targetId: listing.id,
                                  title: listing.title,
                                  ownerName: listing.ownerDisplayName,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      OutlinedButton.icon(
                        icon: Icon(
                          propertyRepo.isInCompare(listing.id)
                              ? Icons.check_circle_rounded
                              : Icons.compare_arrows_rounded,
                          size: 17,
                          color: AppColors.primary,
                        ),
                        label: Text(
                          propertyRepo.isInCompare(listing.id)
                              ? context.tr('তুলনায় যুক্ত (${propertyRepo.compareListingIds.length})', 'In Compare (${propertyRepo.compareListingIds.length})')
                              : context.tr('তুলনা করুন', 'Compare'),
                        ),
                        onPressed: () {
                          final added = propertyRepo.toggleCompare(listing.id);
                          if (!added) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(context.trRead(
                                  'সর্বোচ্চ ৩টি বাসা একসাথে তুলনা করা যাবে।',
                                  'You can compare up to 3 properties at once.',
                                )),
                              ),
                            );
                          } else if (propertyRepo.compareListingIds.length >= 2) {
                            context.push(RouteNames.compareProperties);
                          }
                        },
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.forum_outlined, size: 17, color: AppColors.primary),
                        label: Text(context.tr('সরাসরি চ্যাট', 'Direct Chat')),
                        onPressed: () => _startDirectChatWithOwner(listing),
                      ),
                      if (listing.contactPhone != null &&
                          listing.contactPhone!.trim().isNotEmpty) ...[
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.call_rounded, size: 17),
                          label: Text(context.tr('কল করুন', 'Call Now')),
                          onPressed: () =>
                              ContactShareHelper.callPhone(listing.contactPhone!),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.chat_rounded, size: 17),
                          label: const Text('WhatsApp'),
                          onPressed: () => ContactShareHelper.openWhatsApp(
                            rawPhone: listing.contactPhone!,
                            message:
                                'আসসালামু আলাইকুম, ToLate অ্যাপে আপনার "${listing.title}" বিজ্ঞাপনটি দেখে যোগাযোগ করছি।',
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (listing.tenantPreference != null ||
                      listing.availableFromMonth != null ||
                      listing.gasType != null ||
                      listing.messRoomType != null ||
                      listing.mealSystem != null) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (listing.messRoomType != null)
                          Chip(
                            avatar: const Icon(Icons.meeting_room_outlined, size: 15),
                            label: Text(listing.messRoomType!, style: const TextStyle(fontSize: 12)),
                          ),
                        if (listing.availableSeats != null && listing.availableSeats! > 0)
                          Chip(
                            avatar: const Icon(Icons.event_seat_outlined, size: 15),
                            label: Text(
                              context.tr('খালি সিট: ${listing.availableSeats}টি', 'Open Seats: ${listing.availableSeats}'),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        if (listing.mealSystem != null)
                          Chip(
                            avatar: const Icon(Icons.restaurant_outlined, size: 15),
                            label: Text(listing.mealSystem!, style: const TextStyle(fontSize: 12)),
                          ),
                        if (listing.utilityBilling != null)
                          Chip(
                            avatar: const Icon(Icons.bolt_outlined, size: 15),
                            label: Text(listing.utilityBilling!, style: const TextStyle(fontSize: 12)),
                          ),
                        if (listing.tenantPreference != null)
                          Chip(
                            avatar: const Icon(Icons.people_outline, size: 15),
                            label: Text(
                              context.tr('ভাড়াটিয়া: ${listing.tenantPreference}', 'Tenant: ${listing.tenantPreference}'),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        if (listing.availableFromMonth != null)
                          Chip(
                            avatar: const Icon(Icons.event_available_outlined, size: 15),
                            label: Text(
                              context.tr('খালি: ${listing.availableFromMonth}', 'Available: ${listing.availableFromMonth}'),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        if (listing.gasType != null)
                          Chip(
                            avatar: const Icon(Icons.local_fire_department_outlined, size: 15),
                            label: Text(listing.gasType!, style: const TextStyle(fontSize: 12)),
                          ),
                      ],
                    ),
                  ],
                  if (context.watch<AuthRepository>().currentUser?.id == listing.ownerUserId) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('মালিক কন্ট্রোল', 'Owner Controls'),
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: Text(context.tr('এডিট করুন', 'Edit')),
                                onPressed: () => _openEditListingDialog(listing),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.error,
                                  side: const BorderSide(color: AppColors.error),
                                ),
                                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                                label: Text(context.tr('মুছে ফেলুন', 'Delete')),
                                onPressed: () => _confirmDeleteListing(listing),
                              ),
                              OutlinedButton.icon(
                                icon: Icon(
                                  listing.isOccupiedOrSold
                                      ? Icons.check_circle_outline
                                      : Icons.block_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  listing.isOccupiedOrSold
                                      ? context.tr('পুনরায় খালি হিসেবে দেখান', 'Mark Available Again')
                                      : (listing.propertyIntent.isRental
                                          ? context.tr('ভাড়া হয়ে গেছে চিহ্নিত করুন', 'Mark as Rented')
                                          : context.tr('বিক্রি হয়ে গেছে চিহ্নিত করুন', 'Mark as Sold')),
                                ),
                                onPressed: () =>
                                    propertyRepo.toggleOccupiedOrSold(listing.id),
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: listing.isFeatured
                                      ? Colors.amber.shade700
                                      : AppColors.accent,
                                  foregroundColor: Colors.white,
                                ),
                                icon: const Icon(Icons.workspace_premium_rounded, size: 16),
                                label: Text(
                                  listing.isFeatured
                                      ? context.tr('ফিচার্ড চালু আছে', 'Featured Active')
                                      : context.tr('বুস্ট / ফিচার্ড করুন (bKash/Nagad)', 'Boost / Feature (bKash/Nagad)'),
                                ),
                                onPressed: () {
                                  final refRepo = context.read<ReferralRepository>();
                                  final freeCredits = refRepo.freeBoostCredits;
                                  showDialog(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text(ctx.tr('ফিচার্ড / বুস্ট বিজ্ঞাপন', 'Feature / Boost Listing')),
                                      content: Text(
                                        listing.isFeatured
                                            ? ctx.tr('আপনি কি ফিচার্ড স্ট্যাটাস বন্ধ করতে চান?', 'Do you want to turn off Featured status?')
                                            : freeCredits > 0
                                                ? ctx.tr(
                                                    'আপনার $freeCreditsটি ফ্রি রেফারেল বুস্ট ক্রেডিট আছে! ১টি ফ্রি ক্রেডিট ব্যবহার করে ৭ দিনের জন্য হোম পেজের সবার উপরে হাইলাইট করুন।',
                                                    'You have $freeCredits Free Referral Boost credit(s)! Use 1 credit to highlight your listing at the top for 7 days.',
                                                  )
                                                : ctx.tr(
                                                    'ফিচার্ড করলে আপনার বিজ্ঞাপনটি হোম পেজের সবার উপরে হাইলাইট হয়ে দেখাবে।\n\nপেমেন্ট মাধ্যম: bKash / Nagad (প্যাকেজ: ৭ দিন — ৳ ১৯৯) অথবা ৫ জন বন্ধুকে রেফার করে ফ্রি বুস্ট জিতুন!',
                                                    'Featuring highlights your listing at the top of the Home feed.\n\nPayment: bKash / Nagad (7 days — ৳ 199) or invite 5 friends to earn a free boost!',
                                                  ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: Text(ctx.tr('বাতিল', 'Cancel')),
                                        ),
                                        ElevatedButton(
                                          onPressed: () async {
                                            Navigator.pop(ctx);
                                            if (!listing.isFeatured && freeCredits > 0) {
                                              await refRepo.consumeFreeBoostCredit();
                                            }
                                            await propertyRepo.toggleFeaturedBoost(listing.id);
                                          },
                                          child: Text(
                                            listing.isFeatured
                                                ? ctx.tr('বন্ধ করুন', 'Turn Off')
                                                : (freeCredits > 0
                                                    ? ctx.tr('ফ্রি ক্রেডিট দিয়ে চালু করুন', 'Use Free Credit')
                                                    : ctx.tr('চালু করুন', 'Activate')),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Verification badges with interactive explanation
                  if (listing.verificationBadges.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      children: listing.verificationBadges.map((badge) {
                        return ActionChip(
                          avatar: const Icon(Icons.verified, size: 16, color: AppColors.verifiedBadge),
                          label: Text(isEn ? badge.titleEn : badge.titleBn),
                          onPressed: () => _showBadgeExplanation(badge),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Specs Grid (Only show relevant non-zero specs)
                  if (hasAnySpec) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.subtleBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceAround,
                        spacing: 16,
                        runSpacing: 12,
                        children: [
                          if (listing.landQuantity != null && listing.landQuantity! > 0)
                            _specBlock(
                              Icons.landscape_outlined,
                              '${listing.landQuantity! % 1 == 0 ? listing.landQuantity!.toInt() : listing.landQuantity!.toStringAsFixed(1)}',
                              isEn ? (listing.landUnit?.labelEn ?? 'Decimal') : (listing.landUnit?.labelBn ?? 'শতাংশ'),
                            ),
                          if (listing.bedrooms > 0)
                            _specBlock(Icons.bed_outlined, '${listing.bedrooms}', context.tr('বেডরুম', 'Bedrooms')),
                          if (listing.bathrooms > 0)
                            _specBlock(Icons.bathtub_outlined, '${listing.bathrooms}', context.tr('বাথরুম', 'Bathrooms')),
                          if (listing.balconies > 0)
                            _specBlock(Icons.balcony_outlined, '${listing.balconies}', context.tr('বারান্দা', 'Balconies')),
                          if (listing.areaSqFt > 0)
                            _specBlock(
                              Icons.square_foot_outlined,
                              '${listing.areaSqFt.toInt()}',
                              context.tr('স্কয়ার ফিট', 'Sq. Ft'),
                            ),
                          if (listing.floorNumber != null)
                            _specBlock(
                              Icons.stairs_outlined,
                              listing.floorNumber == 0
                                  ? context.tr('নিচতলা', 'Ground')
                                  : context.tr('${listing.floorNumber} তলা', 'Floor ${listing.floorNumber}'),
                              listing.totalBuildingFloors != null && listing.totalBuildingFloors! > 0
                                  ? context.tr('মোট ${listing.totalBuildingFloors} তলা', '${listing.totalBuildingFloors}-Story')
                                  : context.tr('ফ্লোর', 'Floor'),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Description
                  Text(context.tr('বিস্তারিত বিবরণ', 'Description'), style: AppTextStyles.headingSmall),
                  const SizedBox(height: 8),
                  Text(listing.description, style: AppTextStyles.bodyLarge),
                  const SizedBox(height: 20),

                  // Amenities
                  if (listing.amenities.isNotEmpty) ...[
                    Text(context.tr('সুযোগ-সুবিধা সমূহ', 'Amenities'), style: AppTextStyles.headingSmall),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: listing.amenities.map((a) {
                        return Chip(
                          backgroundColor: context.cardBg,
                          side: BorderSide(color: context.borderCol),
                          label: Text(a, style: AppTextStyles.bodySmall),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Walkthrough Video Section
                  if (listing.videoUrl != null && listing.videoUrl!.isNotEmpty) ...[
                    Text(context.tr('প্রপার্টি ওয়াকথ্রু ভিডিও', 'Property Walkthrough Video'), style: AppTextStyles.headingSmall),
                    const SizedBox(height: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final raw = listing.videoUrl!.trim();
                        if (raw.startsWith('http://') || raw.startsWith('https://')) {
                          await launchUrl(
                            Uri.parse(raw),
                            mode: LaunchMode.externalApplication,
                          );
                        } else if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(context.trRead(
                                'ভিডিওটি লোকালি সংযুক্ত আছে। ক্লাউড Storage চালু করলে সরাসরি প্লে হবে।',
                                'Video is attached locally. Enable cloud Storage to stream directly.',
                              )),
                            ),
                          );
                        }
                      },
                      child: Container(
                        height: 170,
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.play_circle_fill_rounded, size: 54, color: Colors.white),
                              const SizedBox(height: 8),
                              Text(context.tr('ভিডিও দেখতে চাপুন', 'Tap to Play Video'), style: const TextStyle(color: Colors.white)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Verified Tenant Reviews Section — ONLY for rental listings
                  if (listing.propertyIntent.isRental) ...[
                    const Divider(),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.chat_bubble_outline_rounded, size: 20, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.tr('ভাড়াটিয়া রিভিউ ও অভিজ্ঞতা', 'Tenant Reviews & Experiences'),
                            style: AppTextStyles.headingSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TenancyVerificationActionBar(listing: listing),
                    const SizedBox(height: 14),
                    ReviewsListView(
                      listingId: listing.id,
                      listingTitle: listing.title,
                      buildingId: listing.buildingId,
                      unitId: listing.unitId,
                      ownerUserId: listing.ownerUserId,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _specBlock(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        Text(label, style: AppTextStyles.bodySmall),
      ],
    );
  }
}

