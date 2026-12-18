import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/models/property_listing_model.dart';
import '../validation/money_validator.dart';
import 'maps_link_helper.dart';

/// Helper for 1-tap Phone Call, WhatsApp chat, and Listing Share across Bangladesh.
class ContactShareHelper {
  /// Normalizes a Bangladesh phone number to international digits (e.g. 88017XXXXXXXX).
  static String normalizeBdWhatsAppDigits(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('880')) return digits;
    if (digits.startsWith('0')) return '88$digits';
    if (digits.length == 10 && digits.startsWith('1')) return '880$digits';
    return digits;
  }

  /// Launches the device dialer with the given phone number.
  static Future<bool> callPhone(String rawPhone) async {
    final clean = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.isEmpty) return false;
    final uri = Uri(scheme: 'tel', path: clean);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Opens WhatsApp chat with a pre-filled Bangla inquiry message.
  static Future<bool> openWhatsApp({
    required String rawPhone,
    required String message,
  }) async {
    final digits = normalizeBdWhatsAppDigits(rawPhone);
    if (digits.isEmpty) return false;
    final uri = Uri.https('wa.me', '/$digits', {'text': message});
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Builds a rich Bangla share text for WhatsApp / Facebook / SMS.
  static String buildListingShareText(PropertyListingModel listing) {
    final buffer = StringBuffer();
    buffer.writeln('🏠 ${listing.propertyIntent.displayNameBn} — ToLate Bangladesh');
    buffer.writeln('📌 ${listing.title}');
    buffer.writeln(
      '💰 ${MoneyValidator.formatBdt(listing.price)}${listing.propertyIntent.isRental ? ' /মাস' : ''}'
      '${listing.isPriceNegotiable ? ' (আলোচনা সাপেক্ষ)' : ''}',
    );
    buffer.writeln('📍 ${listing.area}, ${listing.upazilaThana}, ${listing.district}');
    if (listing.tenantPreference != null && listing.tenantPreference!.isNotEmpty) {
      buffer.writeln('👥 ভাড়াটিয়ার ধরন: ${listing.tenantPreference}');
    }
    if (listing.availableFromMonth != null && listing.availableFromMonth!.isNotEmpty) {
      buffer.writeln('📅 ওঠার সময়: ${listing.availableFromMonth}');
    }
    if (listing.gasType != null && listing.gasType!.isNotEmpty) {
      buffer.writeln('🔥 গ্যাস: ${listing.gasType}');
    }
    if (listing.contactPhone != null && listing.contactPhone!.isNotEmpty) {
      buffer.writeln('📞 যোগাযোগ: ${listing.contactPhone}');
    }
    if ((listing.googleMapsUrl != null && listing.googleMapsUrl!.isNotEmpty) ||
        (listing.latitude != null && listing.longitude != null)) {
      final mapUri = MapsLinkHelper.buildLaunchUri(
        googleMapsUrl: listing.googleMapsUrl,
        latitude: listing.latitude,
        longitude: listing.longitude,
      );
      buffer.writeln('🗺️ ম্যাপ: $mapUri');
    }
    return buffer.toString().trim();
  }

  /// Opens WhatsApp share picker with the formatted listing text.
  static Future<bool> shareListingViaWhatsApp(PropertyListingModel listing) async {
    final text = buildListingShareText(listing);
    final uri = Uri.https('wa.me', '/', {'text': text});
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Copies formatted listing text to clipboard and shows a confirmation SnackBar.
  static Future<void> copyListingShareText(
    BuildContext context,
    PropertyListingModel listing,
  ) async {
    final text = buildListingShareText(listing);
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('বিজ্ঞাপনের তথ্য কপি হয়েছে! এখন WhatsApp বা Facebook-এ পেস্ট করে শেয়ার করুন।'),
        ),
      );
    }
  }
}
