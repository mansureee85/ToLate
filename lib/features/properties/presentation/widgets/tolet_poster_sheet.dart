import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../core/constants/property_enums.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/contact_share_helper.dart';
import '../../../../core/services/listing_media_service.dart';
import '../../../../core/validation/money_validator.dart';
import '../../../../data/models/property_listing_model.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/property_repository.dart';

/// Auto-generated shareable Bangladesh "টু-লেট / বাসা চাই / বিক্রয়" Poster Sheet
/// with 8 rich gradient themes, WhatsApp share, Copy text, and 1-tap Attach-to-Post as PNG!
class ToLetPosterSheet extends StatefulWidget {
  final PropertyListingModel listing;

  /// Optional callback when used inside the Post Wizard before publishing.
  /// Receives the uploaded poster image URL (Cloudinary or data URI).
  final ValueChanged<String>? onPosterAttached;

  const ToLetPosterSheet({
    super.key,
    required this.listing,
    this.onPosterAttached,
  });

  static Future<void> show(
    BuildContext context,
    PropertyListingModel listing, {
    ValueChanged<String>? onPosterAttached,
  }) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ToLetPosterSheet(
        listing: listing,
        onPosterAttached: onPosterAttached,
      ),
    );
  }

  @override
  State<ToLetPosterSheet> createState() => _ToLetPosterSheetState();
}

class _ToLetPosterSheetState extends State<ToLetPosterSheet> {
  final GlobalKey _posterKey = GlobalKey();
  int _selectedTheme = 0;
  bool _isAttaching = false;

  static const List<({String bn, String en, List<Color> colors})> _themes = [
    (bn: 'সবুজ', en: 'Emerald', colors: [Color(0xFF004D38), Color(0xFF008962)]),
    (bn: 'লাল', en: 'Red', colors: [Color(0xFF991B1B), Color(0xFFDC2626)]),
    (bn: 'নীল', en: 'Blue', colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)]),
    (bn: 'পার্পল', en: 'Purple', colors: [Color(0xFF4C1D95), Color(0xFF7C3AED)]),
    (bn: 'কমলা', en: 'Coral', colors: [Color(0xFF9A3412), Color(0xFFEA580C)]),
    (bn: 'টিল', en: 'Teal', colors: [Color(0xFF115E59), Color(0xFF0D9488)]),
    (bn: 'গোলাপি', en: 'Rose', colors: [Color(0xFF881337), Color(0xFFE11D48)]),
    (bn: 'ডার্ক', en: 'Midnight', colors: [Color(0xFF0F172A), Color(0xFF334155)]),
  ];

  List<Color> get _gradientColors => _themes[_selectedTheme].colors;

  String _dedupe(String input) => input.trim().replaceAllMapped(
        RegExp(r'\b(.{3,}?)\s+\1\b', caseSensitive: false),
        (m) => m.group(1)!,
      );

  Future<void> _captureAndAttachPoster() async {
    setState(() => _isAttaching = true);
    try {
      final boundary =
          _posterKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('পোস্টার রেন্ডার হয়নি, আবার চেষ্টা করুন।');
      }
      final image = await boundary.toImage(pixelRatio: 2.2);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('ছবি তৈরি করা যায়নি।');
      }
      final bytes = byteData.buffer.asUint8List();
      final uid = context.read<AuthRepository>().currentUser?.id ??
          widget.listing.ownerUserId;
      final uploadedUrl = await ListingMediaService.uploadListingPhoto(
        ownerUserId: uid,
        bytes: bytes,
        mimeType: 'image/png',
      );
      if (!mounted) return;

      if (widget.onPosterAttached != null) {
        widget.onPosterAttached!(uploadedUrl);
      } else {
        await context
            .read<PropertyRepository>()
            .attachPosterPhoto(widget.listing.id, uploadedUrl);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.trRead(
                'রঙিন পোস্টারটি আপনার পোস্টে ছবি হিসেবে যুক্ত হয়েছে!',
                'Colorful poster attached to your post!',
              ),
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
      if (mounted) setState(() => _isAttaching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final l = widget.listing;
    final isHouseWanted = l.propertyIntent == PropertyIntent.houseWanted;
    final isRental = l.propertyIntent.isRental;

    final ribbonText = isHouseWanted
        ? context.tr('🔍 বাসা চাই • HOUSE WANTED', '🔍 HOUSE WANTED')
        : isRental
            ? context.tr('🏠 টু-লেট • TO-LET', '🏠 TO-LET')
            : context.tr('🏡 বিক্রয় বিজ্ঞাপন', '🏡 FOR SALE');

    final sheetTitle = isHouseWanted
        ? context.tr('বাসা চাই পোস্টার তৈরি করুন', 'Create House Wanted Poster')
        : isRental
            ? context.tr('টু-লেট পোস্টার তৈরি করুন', 'Create To-Let Poster')
            : context.tr('বিক্রয় পোস্টার তৈরি করুন', 'Create Sale Poster');

    final cleanTitle = _dedupe(l.title);
    final cleanArea = _dedupe(l.area);

    final specParts = <String>[
      if (l.bedrooms > 0) isEn ? '${l.bedrooms} Bed' : '${l.bedrooms} বেডরুম',
      if (l.bathrooms > 0) isEn ? '${l.bathrooms} Bath' : '${l.bathrooms} বাথরুম',
      if (l.balconies > 0) isEn ? '${l.balconies} Balcony' : '${l.balconies} বারান্দা',
      if (l.areaSqFt > 0) isEn ? '${l.areaSqFt.toInt()} sq.ft' : '${l.areaSqFt.toInt()} বর্গফুট',
      if (l.floorNumber != null)
        '${l.floorNumber == 0 ? (isEn ? "Ground Floor" : "নিচতলা") : (isEn ? "Floor ${l.floorNumber}" : "${l.floorNumber} তলা")}'
        '${(l.totalBuildingFloors != null && l.totalBuildingFloors! > 0) ? (isEn ? " / ${l.totalBuildingFloors}-Story" : " / ${l.totalBuildingFloors} তলা ভবন") : ""}',
      if (l.landQuantity != null && l.landQuantity! > 0)
        '${l.landQuantity!.toStringAsFixed(l.landQuantity! % 1 == 0 ? 0 : 1)} ${isEn ? (l.landUnit?.labelEn ?? "Decimal") : (l.landUnit?.labelBn ?? "শতাংশ")}',
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        MediaQuery.of(context).padding.bottom + 18,
      ),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    sheetTitle,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16.5,
                      color: context.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 8 Theme Color Selector Strip
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _themes.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final t = _themes[idx];
                  return _themeDot(idx, isEn ? t.en : t.bn, t.colors.last);
                },
              ),
            ),
            const SizedBox(height: 14),

            // Branded Auto Poster Card (captured cleanly as PNG via RepaintBoundary)
            RepaintBoundary(
              key: _posterKey,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _gradientColors,
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: _gradientColors.first.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      // Top Poster Ribbon
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          ribbonText,
                          style: TextStyle(
                            color: _gradientColors.first,
                            fontWeight: FontWeight.w900,
                            fontSize: 14.5,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Title
                      Text(
                        cleanTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Price / Budget Highlight Box
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white30),
                        ),
                        child: Text(
                          '${isHouseWanted ? (isEn ? "Budget: " : "বাজেট: ") : ""}'
                          '${MoneyValidator.formatBdt(l.price)}'
                          '${(isRental || isHouseWanted) ? (isEn ? " /mo" : " /মাস") : ""}'
                          '${l.isPriceNegotiable ? (isEn ? " (Negotiable)" : " (আলোচনা সাপেক্ষ)") : ""}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Specs & Tags
                      if (specParts.isNotEmpty)
                        Text(
                          specParts.join(' • '),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (l.tenantPreference != null ||
                          l.availableFromMonth != null ||
                          l.gasType != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          [
                            if (l.tenantPreference != null) l.tenantPreference!,
                            if (l.availableFromMonth != null) 'খালি: ${l.availableFromMonth}',
                            if (l.gasType != null) l.gasType!,
                          ].join(' • '),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                      const SizedBox(height: 10),

                      // Location
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.location_on, size: 15, color: Colors.white),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '$cleanArea, ${l.upazilaThana}, ${l.district}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (l.contactPhone != null && l.contactPhone!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          context.tr('📞 যোগাযোগ: ${l.contactPhone}', '📞 Contact: ${l.contactPhone}'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Divider(color: Colors.white24, height: 1),
                      const SizedBox(height: 8),
                      Text(
                        context.tr(
                          'ToLate Bangladesh App • যাচাইকৃত বাসা ও ভাড়াটিয়া রিভিউ',
                          'ToLate Bangladesh App • Verified Homes & Tenant Reviews',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Primary CTA: Post / Attach this Poster as the post's image!
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _gradientColors.last,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _isAttaching
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_photo_alternate_rounded, size: 20),
                label: Text(
                  context.tr(
                    'অ্যাপে পোস্টার ছবি হিসেবে যুক্ত করুন',
                    'Attach Poster Image to Post',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                onPressed: _isAttaching ? null : _captureAndAttachPoster,
              ),
            ),
            const SizedBox(height: 10),

            // Secondary Share Buttons: WhatsApp & Copy
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: Text(context.tr('WhatsApp শেয়ার', 'WhatsApp')),
                    onPressed: () => ContactShareHelper.shareListingViaWhatsApp(l),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(context.tr('টেক্সট কপি', 'Copy Text')),
                    onPressed: () =>
                        ContactShareHelper.copyListingShareText(context, l),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _themeDot(int index, String label, Color color) {
    final selected = _selectedTheme == index;
    return ChoiceChip(
      selected: selected,
      selectedColor: color.withValues(alpha: 0.2),
      avatar: CircleAvatar(backgroundColor: color, radius: 7),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          color: selected ? color : context.textPrimary,
        ),
      ),
      onSelected: (_) => setState(() => _selectedTheme = index),
    );
  }
}
