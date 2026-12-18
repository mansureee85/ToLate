import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/media/media_picker.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/services/listing_media_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/review_repository.dart';
import 'widgets/star_rating_selector.dart';

class WriteReviewSheet extends StatefulWidget {
  final String? listingId;
  final String? buildingId;
  final String? unitId;
  final String? landlordUserId;
  final bool isFormerTenant;

  const WriteReviewSheet({
    super.key,
    this.listingId,
    this.buildingId,
    this.unitId,
    this.landlordUserId,
    this.isFormerTenant = false,
  });

  static Future<void> show(
    BuildContext context, {
    String? listingId,
    String? buildingId,
    String? unitId,
    String? landlordUserId,
    bool isFormerTenant = false,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WriteReviewSheet(
        listingId: listingId,
        buildingId: buildingId,
        unitId: unitId,
        landlordUserId: landlordUserId,
        isFormerTenant: isFormerTenant,
      ),
    );
  }

  @override
  State<WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends State<WriteReviewSheet> {
  double _landlordRating = 5.0;
  double _propertyRating = 4.0;
  double _neighborhoodRating = 4.5;
  int _tenancyMonths = 12;
  String? _moveOutReason = 'চাকরি বা পড়ার কারণে স্থানান্তর';
  bool _wouldRentAgain = true;

  final TextEditingController _reviewTextController = TextEditingController();
  final MediaPicker _mediaPicker = getPlatformMediaPicker();
  final List<String> _photos = [];
  bool _isUploadingPhoto = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  final List<String> _moveOutOptions = [
    'চাকরি বা পড়ার কারণে স্থানান্তর',
    'ভাড়া বৃদ্ধির কারণে',
    'মালিকের সাথে সমস্যা',
    'ফ্ল্যাটের রক্ষণাবেক্ষণ সমস্যা',
    'এলাকার পরিবেশগত কারণে',
    'পারিবারিক বা ব্যক্তিগত কারণ',
    'অন্যান্য',
  ];

  Future<void> _handleSubmit() async {
    final text = _reviewTextController.text.trim();
    if (text.length < 10) {
      setState(() => _errorMessage = context.trRead(
            'অনুগ্রহ করে কমপক্ষে ১০ অক্ষরের বিবরণ লিখুন।',
            'Please write at least 10 characters.',
          ));
      return;
    }

    final auth = context.read<AuthRepository>();
    if (!auth.isAuthenticated) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final user = auth.currentUser!;
      await context.read<ReviewRepository>().submitReview(
            authorUserId: user.id,
            authorDisplayName: user.displayName ?? 'ভাড়াটিয়া',
            authorAvatarUrl: user.profilePhotoUrl,
            listingId: widget.listingId,
            buildingId: widget.buildingId,
            unitId: widget.unitId,
            landlordUserId: widget.landlordUserId,
            landlordRating: _landlordRating,
            propertyRating: _propertyRating,
            neighborhoodRating: _neighborhoodRating,
            writtenReview: text,
            photoUrls: _photos,
            tenancyDurationMonths: _tenancyMonths,
            moveOutReason: _moveOutReason,
            wouldRentAgain: _wouldRentAgain,
            isFormerTenant: widget.isFormerTenant,
          );

      if (mounted) {
        final msg = context.trRead('আপনার রিভিউটি সফলভাবে জমা হয়েছে!', 'Your review has been submitted!');
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _reviewTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.tr('ভাড়াটিয়া হিসেবে রিভিউ লিখুন', 'Write a Tenant Review'),
                  style: AppTextStyles.headingSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: ListView(
              children: [
                // 1. Star ratings
                StarRatingSelector(
                  label: context.tr('১. বাড়ির মালিকের আচরণ ও সহযোগিতা', '1. Landlord Behavior & Cooperation'),
                  rating: _landlordRating,
                  onRatingChanged: (val) => setState(() => _landlordRating = val),
                ),
                const SizedBox(height: 12),
                StarRatingSelector(
                  label: context.tr('২. ফ্ল্যাটের সার্বিক অবস্থা ও সেবা (পানি, গ্যাস, ইত্যাদি)', '2. Property Condition & Utilities (Water, Gas)'),
                  rating: _propertyRating,
                  onRatingChanged: (val) => setState(() => _propertyRating = val),
                ),
                const SizedBox(height: 12),
                StarRatingSelector(
                  label: context.tr('৩. এলাকার নিরাপত্তা ও যাতায়াত পরিবেশ', '3. Neighborhood Safety & Commute'),
                  rating: _neighborhoodRating,
                  onRatingChanged: (val) => setState(() => _neighborhoodRating = val),
                ),
                const SizedBox(height: 16),

                // 2. Tenancy Duration
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('কতদিন ভাড়া ছিলেন:', 'How long did you stay:'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      value: _tenancyMonths,
                      items: [3, 6, 12, 24, 36].map((m) {
                        return DropdownMenuItem(value: m, child: Text(context.tr('$m মাস', '$m months')));
                      }).toList(),
                      onChanged: (val) => setState(() => _tenancyMonths = val ?? 12),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 3. Move out reason
                AppLabeledField(
                  label: context.tr('বাসা ছাড়ার কারণ (ঐচ্ছিক)', 'Move-out Reason (Optional)'),
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _moveOutReason,
                    decoration: AppLabeledField.decoration(),
                    items: _moveOutOptions
                        .map((opt) => DropdownMenuItem(value: opt, child: Text(opt, style: const TextStyle(fontSize: 13))))
                        .toList(),
                    onChanged: (val) => setState(() => _moveOutReason = val),
                  ),
                ),
                const SizedBox(height: 16),

                // 4. Written review text
                AppTextField(
                  controller: _reviewTextController,
                  label: context.tr('আপনার ব্যক্তিগত অভিজ্ঞতা লিখুন', 'Write Your Experience'),
                  hint: context.tr(
                    'অন্যান্য ভাড়াটিয়াদের উপকারে আসে এমন সত্য ও নিরপেক্ষ মতামত দিন...',
                    'Share an honest review to help future tenants...',
                  ),
                  maxLines: 4,
                  onVoicePressed: context.watch<AiConfigService>().isVoiceEnabled
                      ? () async {
                          final text = await VoiceInputSheet.dictateText(
                            context,
                            title: 'আপনার রিভিউ মুখে বলুন',
                            exampleHint: 'বাড়ি, মালিক ও এলাকার পরিবেশ সম্পর্কে আপনার অভিজ্ঞতা বলুন',
                            fieldHint: 'Tenant review about flat, building, and landlord in Bangladesh',
                            samplePhrases: const [
                              'বাড়ির পরিবেশ শান্ত, ২৪ ঘণ্টা পানি ও গ্যাস থাকে',
                              'মালিকের ব্যবহার ভালো এবং নিরাপত্তা ব্যবস্থা মজবুত',
                            ],
                          );
                          if (text != null && text.isNotEmpty && mounted) {
                            setState(() {
                              _reviewTextController.text =
                                  _reviewTextController.text.trim().isEmpty
                                      ? text
                                      : '${_reviewTextController.text.trim()} $text';
                            });
                          }
                        }
                      : null,
                ),
                const SizedBox(height: 14),

                // 5. Photos only (Disallow video rule)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(
                          'প্রমাণস্বরূপ ছবি যুক্ত করুন (শুধু ছবি, ভিডিও নয়)',
                          'Attach photos as proof (photos only, no video)',
                        ),
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      icon: const Icon(Icons.add_photo_alternate_outlined, size: 16),
                      label: Text(_isUploadingPhoto
                          ? context.tr('আপলোড হচ্ছে...', 'Uploading...')
                          : context.tr('ছবি দিন', 'Add Photo')),
                      onPressed: _isUploadingPhoto
                          ? null
                          : () async {
                              final user = context.read<AuthRepository>().currentUser;
                              if (user == null) return;
                              setState(() => _isUploadingPhoto = true);
                              try {
                                final picked = await _mediaPicker.pickImage(
                                  source: MediaSourceType.gallery,
                                  maxWidth: 1024,
                                  maxHeight: 1024,
                                  imageQuality: 78,
                                );
                                if (picked != null) {
                                  final url = await ListingMediaService.uploadListingPhoto(
                                    ownerUserId: user.id,
                                    bytes: picked.bytes,
                                    mimeType: picked.mimeType,
                                  );
                                  if (mounted) setState(() => _photos.add(url));
                                }
                              } catch (e) {
                                if (mounted) {
                                  setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
                                }
                              } finally {
                                if (mounted) setState(() => _isUploadingPhoto = false);
                              }
                            },
                    ),
                  ],
                ),
                if (_photos.isNotEmpty)
                  SizedBox(
                    height: 64,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: _photos.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final provider = AppImageHelper.provider(entry.value);
                        return Stack(
                          children: [
                            Container(
                              width: 64,
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceVariant,
                                borderRadius: BorderRadius.circular(6),
                                image: provider != null
                                    ? DecorationImage(image: provider, fit: BoxFit.cover)
                                    : null,
                              ),
                            ),
                            Positioned(
                              top: 2,
                              right: 10,
                              child: InkWell(
                                onTap: () => setState(() => _photos.removeAt(idx)),
                                child: const CircleAvatar(
                                  radius: 9,
                                  backgroundColor: Colors.black54,
                                  child: Icon(Icons.close, size: 11, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),

                const SizedBox(height: 14),
                // 6. Would rent again?
                SwitchListTile(
                  title: Text(
                    context.tr(
                      'আপনি কি পুনরায় এই বাসা ভাড়া নিতে আগ্রহী থাকবেন?',
                      'Would you rent this home again?',
                    ),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  value: _wouldRentAgain,
                  activeColor: AppColors.primary,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (val) => setState(() => _wouldRentAgain = val),
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(_errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: context.tr('রিভিউ সাবমিট করুন', 'Submit Review'),
              isLoading: _isSubmitting,
              onPressed: _handleSubmit,
            ),
          ),
        ],
      ),
    );
  }
}

