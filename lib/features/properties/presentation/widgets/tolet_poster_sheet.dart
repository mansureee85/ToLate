import 'package:flutter/material.dart';
import '../../../../app/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/contact_share_helper.dart';
import '../../../../core/validation/money_validator.dart';
import '../../../../data/models/property_listing_model.dart';

/// Auto-generated shareable Bangladesh "টু-লেট (TO-LET)" Poster Sheet.
/// Even listings without photos get a crisp, branded poster ready for WhatsApp/Facebook.
class ToLetPosterSheet extends StatefulWidget {
  final PropertyListingModel listing;

  const ToLetPosterSheet({super.key, required this.listing});

  static Future<void> show(BuildContext context, PropertyListingModel listing) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ToLetPosterSheet(listing: listing),
    );
  }

  @override
  State<ToLetPosterSheet> createState() => _ToLetPosterSheetState();
}

class _ToLetPosterSheetState extends State<ToLetPosterSheet> {
  int _selectedTheme = 0; // 0 = Emerald, 1 = Classic Red To-Let, 2 = Royal Blue

  List<Color> get _gradientColors {
    switch (_selectedTheme) {
      case 1:
        return [const Color(0xFFB71C1C), const Color(0xFFD32F2F)];
      case 2:
        return [const Color(0xFF0D47A1), const Color(0xFF1976D2)];
      default:
        return [AppColors.primaryDark, AppColors.primary];
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final l = widget.listing;
    final isRental = l.propertyIntent.isRental;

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
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('অটো টু-লেট পোস্টার', 'Auto To-Let Poster'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Theme color selector pills
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                _themeDot(0, context.tr('সবুজ', 'Emerald'), AppColors.primary),
                _themeDot(1, context.tr('লাল টু-লেট', 'Classic Red'), const Color(0xFFC62828)),
                _themeDot(2, context.tr('নীল', 'Royal Blue'), const Color(0xFF1565C0)),
              ],
            ),
            const SizedBox(height: 14),

            // Branded Auto To-Let Poster Card
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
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
                        isRental
                            ? context.tr('🏠 টু-লেট • TO-LET', '🏠 TO-LET')
                            : context.tr('🏡 বিক্রয় বিজ্ঞাপন', '🏡 FOR SALE'),
                        style: TextStyle(
                          color: _gradientColors.first,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Category & Title
                    Text(
                      l.propertyIntent.displayName(isEn),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Price Highlight Box
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white30),
                      ),
                      child: Text(
                        '${MoneyValidator.formatBdt(l.price)}${isRental ? ' /মাস' : ''}'
                        '${l.isPriceNegotiable ? ' (আলোচনা সাপেক্ষ)' : ''}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 18,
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
                            '${l.area}, ${l.upazilaThana}, ${l.district}',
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
            const SizedBox(height: 16),

            // Share Action Buttons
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
                    label: Text(context.tr('WhatsApp শেয়ার', 'Share on WhatsApp')),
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
                    label: Text(context.tr('পোস্টার টেক্সট কপি', 'Copy Poster Text')),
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
      selectedColor: color.withValues(alpha: 0.18),
      avatar: CircleAvatar(backgroundColor: color, radius: 7),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          color: selected ? color : AppColors.textPrimary,
        ),
      ),
      onSelected: (_) => setState(() => _selectedTheme = index),
    );
  }
}
