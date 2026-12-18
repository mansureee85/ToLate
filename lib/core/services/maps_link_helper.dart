import 'package:url_launcher/url_launcher.dart';

/// Parsed latitude/longitude coordinates.
class LatLngPair {
  final double latitude;
  final double longitude;

  const LatLngPair(this.latitude, this.longitude);
}

/// Utility for parsing, validating, and launching Google Maps location links.
class MapsLinkHelper {
  /// Extracts latitude and longitude from common Google Maps links or raw "lat, lng" text.
  static LatLngPair? parseLatLng(String? input) {
    if (input == null || input.trim().isEmpty) return null;
    final text = input.trim();

    // Pattern 1: @lat,lng (e.g., https://www.google.com/maps/@24.3745,88.6042,17z)
    final atMatch = RegExp(r'@(-?\d+\.\d+),(-?\d+\.\d+)').firstMatch(text);
    if (atMatch != null) {
      return _toValidPair(atMatch.group(1), atMatch.group(2));
    }

    // Pattern 2: q=lat,lng or query=lat,lng
    final qMatch = RegExp(r'(?:q|query)=(-?\d+\.\d+),(-?\d+\.\d+)').firstMatch(text);
    if (qMatch != null) {
      return _toValidPair(qMatch.group(1), qMatch.group(2));
    }

    // Pattern 3: !3dLAT!4dLNG (Google Maps embed / place URLs)
    final bangMatch = RegExp(r'!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)').firstMatch(text);
    if (bangMatch != null) {
      return _toValidPair(bangMatch.group(1), bangMatch.group(2));
    }

    // Pattern 4: Plain "24.3745, 88.6042"
    final plainMatch = RegExp(r'^\s*(-?\d+\.\d+)\s*,\s*(-?\d+\.\d+)\s*$').firstMatch(text);
    if (plainMatch != null) {
      return _toValidPair(plainMatch.group(1), plainMatch.group(2));
    }

    return null;
  }

  static LatLngPair? _toValidPair(String? latStr, String? lngStr) {
    final lat = double.tryParse(latStr ?? '');
    final lng = double.tryParse(lngStr ?? '');
    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return LatLngPair(lat, lng);
  }

  /// Builds a clean Google Maps launch URI from a link, coordinates, or fallback address.
  static Uri buildLaunchUri({
    String? googleMapsUrl,
    double? latitude,
    double? longitude,
    String? fallbackQuery,
  }) {
    final trimmed = googleMapsUrl?.trim() ?? '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final parsed = Uri.tryParse(trimmed);
      if (parsed != null) return parsed;
    }

    final parsedCoords = parseLatLng(trimmed);
    final lat = latitude ?? parsedCoords?.latitude;
    final lng = longitude ?? parsedCoords?.longitude;
    if (lat != null && lng != null) {
      return Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    }

    final query = (fallbackQuery ?? '').trim().isNotEmpty
        ? fallbackQuery!.trim()
        : 'Bangladesh';
    return Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });
  }

  /// Opens Google Maps in the external Maps app or browser.
  static Future<bool> openGoogleMaps({
    String? googleMapsUrl,
    double? latitude,
    double? longitude,
    String? fallbackQuery,
  }) async {
    final uri = buildLaunchUri(
      googleMapsUrl: googleMapsUrl,
      latitude: latitude,
      longitude: longitude,
      fallbackQuery: fallbackQuery,
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
