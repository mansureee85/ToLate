import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'cloudinary_service.dart';
import 'firebase_service.dart';

/// Profile & Cover Photo Upload and Management Service.
/// Uploads to Firebase Storage when enabled, and falls back seamlessly to a
/// compact data URI so gallery/camera uploads never fail on-device.
class ProfileMediaService {
  static String _toDataUri(Uint8List bytes, String mimeType) {
    final safeMime = mimeType.startsWith('image/') ? mimeType : 'image/jpeg';
    return 'data:$safeMime;base64,${base64Encode(bytes)}';
  }

  /// Upload profile picture (Cloudinary CDN first -> Firebase Storage -> compact data URI fallback).
  static Future<String> uploadProfilePhoto({
    required String userId,
    required Uint8List bytes,
    String mimeType = 'image/jpeg',
  }) async {
    final cloudinaryUrl = await CloudinaryService.uploadImageBytes(
      bytes: bytes,
      folder: 'tolate/profiles',
      fileName: 'profile_$userId.png',
    );
    if (cloudinaryUrl != null) return cloudinaryUrl;

    if (FirebaseService.isConfigured) {
      try {
        final storage = FirebaseService.storage ?? FirebaseStorage.instance;
        final ref = storage.ref().child('users/$userId/profile.jpg');
        final metadata = SettableMetadata(
          contentType: mimeType,
          customMetadata: {
            'uploadedAt': DateTime.now().toIso8601String(),
            'type': 'profile_picture',
          },
        );

        final uploadTask = await ref
            .putData(bytes, metadata)
            .timeout(const Duration(seconds: 10));
        final downloadUrl = await uploadTask.ref.getDownloadURL();
        debugPrint('[ProfileMediaService] Profile photo uploaded to Storage: $downloadUrl');
        return downloadUrl;
      } catch (e) {
        debugPrint('[ProfileMediaService] Storage unavailable, using local persisted image: $e');
      }
    }
    return _toDataUri(bytes, mimeType);
  }

  /// Upload cover photo (Cloudinary CDN first -> Firebase Storage -> compact data URI fallback).
  static Future<String> uploadCoverPhoto({
    required String userId,
    required Uint8List bytes,
    String mimeType = 'image/jpeg',
  }) async {
    final cloudinaryUrl = await CloudinaryService.uploadImageBytes(
      bytes: bytes,
      folder: 'tolate/covers',
      fileName: 'cover_$userId.png',
    );
    if (cloudinaryUrl != null) return cloudinaryUrl;

    if (FirebaseService.isConfigured) {
      try {
        final storage = FirebaseService.storage ?? FirebaseStorage.instance;
        final ref = storage.ref().child('users/$userId/cover.jpg');
        final metadata = SettableMetadata(
          contentType: mimeType,
          customMetadata: {
            'uploadedAt': DateTime.now().toIso8601String(),
            'type': 'cover_photo',
          },
        );

        final uploadTask = await ref
            .putData(bytes, metadata)
            .timeout(const Duration(seconds: 10));
        final downloadUrl = await uploadTask.ref.getDownloadURL();
        debugPrint('[ProfileMediaService] Cover photo uploaded to Storage: $downloadUrl');
        return downloadUrl;
      } catch (e) {
        debugPrint('[ProfileMediaService] Storage unavailable, using local persisted image: $e');
      }
    }
    return _toDataUri(bytes, mimeType);
  }

  /// Delete profile picture from Firebase Storage
  static Future<void> deleteProfilePhoto(String userId) async {
    try {
      final storage = FirebaseService.storage ?? FirebaseStorage.instance;
      final ref = storage.ref().child('users/$userId/profile.jpg');
      await ref.delete().timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('[ProfileMediaService] Delete profile photo notice: $e');
    }
  }

  /// Delete cover photo from Firebase Storage
  static Future<void> deleteCoverPhoto(String userId) async {
    try {
      final storage = FirebaseService.storage ?? FirebaseStorage.instance;
      final ref = storage.ref().child('users/$userId/cover.jpg');
      await ref.delete().timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('[ProfileMediaService] Delete cover photo notice: $e');
    }
  }

  /// Best-effort sync of user's photo URLs (or compact data URIs) to Firestore.
  static Future<void> updateFirestoreUserPhotos({
    required String userId,
    required String? profilePhotoUrl,
    required String? coverPhotoUrl,
    required bool updateProfile,
    required bool updateCover,
  }) async {
    if (!FirebaseService.isConfigured) return;
    bool isCloudSafe(String? url) {
      if (url == null || url.isEmpty) return false;
      if (url.startsWith('http')) return true;
      return url.startsWith('data:image/') && url.length <= 420000;
    }

    final cloudProfile = isCloudSafe(profilePhotoUrl) ? profilePhotoUrl : null;
    final cloudCover = isCloudSafe(coverPhotoUrl) ? coverPhotoUrl : null;

    if ((updateProfile && cloudProfile == null && profilePhotoUrl != null) &&
        (updateCover && cloudCover == null && coverPhotoUrl != null)) {
      return;
    }

    try {
      final firestore = FirebaseService.firestore ?? FirebaseFirestore.instance;
      final updates = <String, dynamic>{
        'updatedAt': DateTime.now().toIso8601String(),
      };
      if (updateProfile && (cloudProfile != null || profilePhotoUrl == null)) {
        updates['profilePhotoUrl'] = cloudProfile;
      }
      if (updateCover && (cloudCover != null || coverPhotoUrl == null)) {
        updates['coverPhotoUrl'] = cloudCover;
      }

      await firestore
          .collection('users')
          .doc(userId)
          .set(updates, SetOptions(merge: true))
          .timeout(const Duration(seconds: 6));
      debugPrint('[ProfileMediaService] Firestore user photos updated.');
    } catch (e) {
      debugPrint('[ProfileMediaService] Firestore sync skipped (non-fatal): $e');
    }
  }
}
