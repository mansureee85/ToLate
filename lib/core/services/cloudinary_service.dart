import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Cloudinary unsigned image upload service for ToLate.
/// Stores profile photos, cover photos, and property listing photos on Cloudinary CDN
/// with automatic `f_auto,q_auto` compression and zero secrets embedded in the app.
class CloudinaryService {
  static const String _cloudName = String.fromEnvironment('CLOUDINARY_CLOUD_NAME');
  static const String _uploadPreset = String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET');

  static bool get isConfigured =>
      _cloudName.trim().isNotEmpty && _uploadPreset.trim().isNotEmpty;

  /// Uploads raw image bytes to Cloudinary under [folder] (e.g. `tolate/profiles`).
  /// Returns the optimized `https://res.cloudinary.com/...` URL, or `null` on failure.
  static Future<String?> uploadImageBytes({
    required Uint8List bytes,
    required String folder,
    String fileName = 'image.jpg',
  }) async {
    if (!isConfigured || bytes.isEmpty) return null;

    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/${_cloudName.trim()}/image/upload',
      );
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset.trim()
        ..fields['folder'] = folder
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: fileName,
          ),
        );

      final streamed = await request.send().timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final secureUrl = decoded['secure_url']?.toString();
        if (secureUrl != null && secureUrl.startsWith('http')) {
          // Inject automatic format & quality optimization for fast mobile loading
          final optimized = secureUrl.replaceFirst(
            '/image/upload/',
            '/image/upload/f_auto,q_auto/',
          );
          debugPrint('[CloudinaryService] Uploaded to $optimized');
          return optimized;
        }
      } else {
        debugPrint(
          '[CloudinaryService] Upload failed (${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      debugPrint('[CloudinaryService] Upload error: $e');
    }
    return null;
  }
}
