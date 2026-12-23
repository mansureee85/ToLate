import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/firebase_safe_helper.dart';
import '../../features/admin/domain/entities/app_config.dart';

class AppConfigNotifier extends ValueNotifier<AppConfig> {
  static final AppConfigNotifier instance = AppConfigNotifier._();
  static const String _cacheKey = 'app_config_v1';

  AppConfigNotifier._() : super(AppConfig.defaults());

  Future<void> init() async {
    // 1. Instant load from local cache
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_cacheKey);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        value = AppConfig.fromJson(cachedJson);
      }
    } catch (e) {
      debugPrint('Error loading cached config: $e');
    }

    // 2. Background Firestore listener / fetch
    try {
      _listenToRemoteChanges();
    } catch (e) {
      debugPrint('Firestore remote listener init error: $e');
    }
  }

  void _listenToRemoteChanges() {
    final db = FirebaseSafeHelper.firestore;
    if (db == null) return;

    try {
      db
          .collection('adminConfig')
          .doc('branding')
          .snapshots()
          .listen((doc) {
        if (doc.exists && doc.data() != null) {
          final branding = BrandingConfig.fromMap(doc.data()!);
          updateBranding(branding, saveToCache: true, pushToFirestore: false);
        }
      }, onError: (e) => debugPrint('Branding sync error: $e'));

      db
          .collection('adminConfig')
          .doc('theme')
          .snapshots()
          .listen((doc) {
        if (doc.exists && doc.data() != null) {
          final theme = ThemeConfig.fromMap(doc.data()!);
          updateTheme(theme, saveToCache: true, pushToFirestore: false);
        }
      }, onError: (e) => debugPrint('Theme sync error: $e'));

      db
          .collection('adminConfig')
          .doc('content')
          .snapshots()
          .listen((doc) {
        if (doc.exists && doc.data() != null) {
          final content = ContentConfig.fromMap(doc.data()!);
          updateContent(content, saveToCache: true, pushToFirestore: false);
        }
      }, onError: (e) => debugPrint('Content sync error: $e'));

      db
          .collection('adminConfig')
          .doc('featureFlags')
          .snapshots()
          .listen((doc) {
        if (doc.exists && doc.data() != null) {
          final flags = FeatureFlags.fromMap(doc.data()!);
          updateFeatureFlags(flags, saveToCache: true, pushToFirestore: false);
        }
      }, onError: (e) => debugPrint('FeatureFlags sync error: $e'));
    } catch (e) {
      debugPrint('Error attaching firestore listeners: $e');
    }
  }

  Future<void> updateBranding(
    BrandingConfig branding, {
    bool saveToCache = true,
    bool pushToFirestore = true,
  }) async {
    value = value.copyWith(branding: branding);
    if (saveToCache) await _persistCache();
    final db = FirebaseSafeHelper.firestore;
    if (pushToFirestore && db != null) {
      try {
        await db
            .collection('adminConfig')
            .doc('branding')
            .set(branding.toMap(), SetOptions(merge: true));
      } catch (e) {
        debugPrint('Failed to push branding to Firestore: $e');
      }
    }
  }

  Future<void> updateTheme(
    ThemeConfig theme, {
    bool saveToCache = true,
    bool pushToFirestore = true,
  }) async {
    value = value.copyWith(theme: theme);
    if (saveToCache) await _persistCache();
    final db = FirebaseSafeHelper.firestore;
    if (pushToFirestore && db != null) {
      try {
        await db
            .collection('adminConfig')
            .doc('theme')
            .set(theme.toMap(), SetOptions(merge: true));
      } catch (e) {
        debugPrint('Failed to push theme to Firestore: $e');
      }
    }
  }

  Future<void> updateContent(
    ContentConfig content, {
    bool saveToCache = true,
    bool pushToFirestore = true,
  }) async {
    value = value.copyWith(content: content);
    if (saveToCache) await _persistCache();
    final db = FirebaseSafeHelper.firestore;
    if (pushToFirestore && db != null) {
      try {
        await db
            .collection('adminConfig')
            .doc('content')
            .set(content.toMap(), SetOptions(merge: true));
      } catch (e) {
        debugPrint('Failed to push content to Firestore: $e');
      }
    }
  }

  Future<void> updateFeatureFlags(
    FeatureFlags flags, {
    bool saveToCache = true,
    bool pushToFirestore = true,
  }) async {
    value = value.copyWith(featureFlags: flags);
    if (saveToCache) await _persistCache();
    final db = FirebaseSafeHelper.firestore;
    if (pushToFirestore && db != null) {
      try {
        await db
            .collection('adminConfig')
            .doc('featureFlags')
            .set(flags.toMap(), SetOptions(merge: true));
      } catch (e) {
        debugPrint('Failed to push feature flags to Firestore: $e');
      }
    }
  }

  Future<void> resetToDefaults({bool pushToFirestore = true}) async {
    value = AppConfig.defaults();
    await _persistCache();
    final db = FirebaseSafeHelper.firestore;
    if (pushToFirestore && db != null) {
      try {
        await db.collection('adminConfig').doc('branding').set(value.branding.toMap());
        await db.collection('adminConfig').doc('theme').set(value.theme.toMap());
        await db.collection('adminConfig').doc('content').set(value.content.toMap());
        await db.collection('adminConfig').doc('featureFlags').set(value.featureFlags.toMap());
      } catch (e) {
        debugPrint('Failed to reset Firestore config: $e');
      }
    }
  }

  Future<void> _persistCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, value.toJson());
    } catch (e) {
      debugPrint('Failed to cache app config: $e');
    }
  }
}

