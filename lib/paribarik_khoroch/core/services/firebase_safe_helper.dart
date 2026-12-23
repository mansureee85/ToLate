import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Helper to safely access Firebase services without crashing if Firebase
/// is not initialized or running in offline mode.
class FirebaseSafeHelper {
  static bool get isAvailable {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static FirebaseFirestore? get firestore {
    try {
      if (isAvailable) {
        return FirebaseFirestore.instance;
      }
    } catch (e) {
      debugPrint('FirebaseFirestore not accessible: $e');
    }
    return null;
  }

  static FirebaseAuth? get auth {
    try {
      if (isAvailable) {
        return FirebaseAuth.instance;
      }
    } catch (e) {
      debugPrint('FirebaseAuth not accessible: $e');
    }
    return null;
  }
}

