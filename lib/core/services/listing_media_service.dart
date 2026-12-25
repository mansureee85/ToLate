import 'dart:convert';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'cloudinary_service.dart';
import 'firebase_service.dart';

/// Uploads property listing photos and videos to Firebase Storage when enabled,
/// falling back cleanly to persisted base64 data URIs on-device so uploads never fail.
class ListingMediaService {
  static String _toDataUri(Uint8List bytes, String mimeType) {
    final safeMime = mimeType.startsWith('image/') ? mimeType : 'image/jpeg';
    return 'data:$safeMime;base64,${base64Encode(bytes)}';
  }

  /// Uploads a listing photo (Cloudinary CDN first -> Firebase Storage -> data URI fallback).
  static Future<String> uploadListingPhoto({
    required String ownerUserId,
    required Uint8List bytes,
    String mimeType = 'image/jpeg',
  }) async {
    final cloudinaryUrl = await CloudinaryService.uploadImageBytes(
      bytes: bytes,
      folder: 'tolate/listings',
      fileName: 'listing_${ownerUserId}_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    if (cloudinaryUrl != null) return cloudinaryUrl;

    if (FirebaseService.isConfigured) {
      try {
        final storage = FirebaseService.storage ?? FirebaseStorage.instance;
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
        final ref = storage.ref().child('listings/$ownerUserId/$fileName');
        final metadata = SettableMetadata(
          contentType: mimeType,
          customMetadata: {'uploadedAt': DateTime.now().toIso8601String()},
        );
        final task = await ref
            .putData(bytes, metadata)
            .timeout(const Duration(seconds: 10));
        return await task.ref.getDownloadURL();
      } catch (e) {
        debugPrint('[ListingMediaService] Storage unavailable, using local image: $e');
      }
    }
    return _toDataUri(bytes, mimeType);
  }

  /// Uploads a short walkthrough video to Firebase Storage when enabled,
  /// or returns the picked local path reference if Storage is not enabled yet.
  static Future<String> uploadListingVideo({
    required String ownerUserId,
    required Uint8List bytes,
    required String fallbackLocalPath,
    String mimeType = 'video/mp4',
  }) async {
    if (FirebaseService.isConfigured) {
      try {
        final storage = FirebaseService.storage ?? FirebaseStorage.instance;
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.mp4';
        final ref = storage.ref().child('listings/$ownerUserId/videos/$fileName');
        final metadata = SettableMetadata(contentType: mimeType);
        final task = await ref
            .putData(bytes, metadata)
            .timeout(const Duration(seconds: 15));
        return await task.ref.getDownloadURL();
      } catch (e) {
        debugPrint('[ListingMediaService] Video storage unavailable, storing path: $e');
      }
    }
    return fallbackLocalPath.isNotEmpty ? fallbackLocalPath : 'local_video_attached';
  }
}
