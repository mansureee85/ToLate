import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../app/constants/app_constants.dart';
import 'cloud_sync_service.dart';

/// Automatically logs failed, abandoned, or user-reported voice parses to Firestore
/// under `families/{familyCode}/voice_failures` so they can be audited & fixed remotely.
class VoiceFeedbackService {
  static final VoiceFeedbackService instance = VoiceFeedbackService._();
  VoiceFeedbackService._();

  Future<bool> logFailure({
    required String transcript,
    required Map<String, dynamic> parsedSnapshot,
    required String reason, // 'abandoned_unsaved' | 'user_reported'
    String? userNote,
  }) async {
    final clean = transcript.trim();
    if (clean.isEmpty) return false;
    try {
      if (Firebase.apps.isEmpty) return false;
      final familyCode = CloudSyncService.instance.familyCode;
      await FirebaseFirestore.instance
          .collection('families')
          .doc(familyCode)
          .collection('voice_failures')
          .add({
        'transcript': clean,
        'parsedSnapshot': parsedSnapshot,
        'reason': reason,
        'userNote': (userNote ?? '').trim(),
        'deviceUser': AppConstants.isSarminLockedBuild ? AppConstants.userSarmin : AppConstants.userMansur,
        'appVersion': AppConstants.appVersion,
        'buildNumber': 1,
        'status': 'pending',
        'createdAtIso': DateTime.now().toIso8601String(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }
}
