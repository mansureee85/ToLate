import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/repositories/community_members_repository.dart';
import 'firebase_service.dart';

/// Live Admin-controlled App Branding, Theme, Logo, Feature Flags & Announcement service.
/// Persists locally in SharedPreferences and syncs to Firestore (`tolate_app_settings/global`).
class AdminAppConfigService extends ChangeNotifier {
  static const String _storageKey = 'tolate_admin_app_config_v1';
  static const String _collection = 'tolate_app_settings';
  static const String _docId = 'global';

  String _appName = 'ToLate';
  String _appTagline = 'বাসা ভাড়া, মেস ও পারিবারিক হিসাব — এক অ্যাপে';
  String? _customLogoUrl;
  int _primaryColorValue = 0xFF006A4E; // Default ToLate Emerald
  bool _enableDarkMode = false;
  String _announcementText = '';
  bool _enableResidencePrompt = true;
  bool _enableNewMemberAlerts = true;

  String get appName => _appName;
  String get appTagline => _appTagline;
  String? get customLogoUrl => _customLogoUrl;
  Color get primaryColor => Color(_primaryColorValue);
  int get primaryColorValue => _primaryColorValue;
  bool get enableDarkMode => _enableDarkMode;
  String get announcementText => _announcementText;
  bool get enableResidencePrompt => _enableResidencePrompt;
  bool get enableNewMemberAlerts => _enableNewMemberAlerts;

  Future<void> initialize() async {
    await _loadLocal();
    await _syncFromCloud();
  }

  Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      _applyMap(jsonDecode(raw) as Map<String, dynamic>);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _syncFromCloud() async {
    if (!FirebaseService.isConfigured) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection(_collection)
          .doc(_docId)
          .get()
          .timeout(const Duration(seconds: 5));
      if (doc.exists && doc.data() != null) {
        _applyMap(doc.data()!);
        await _saveLocal();
        notifyListeners();
      }
    } catch (_) {}
  }

  void _applyMap(Map<String, dynamic> map) {
    final name = map['appName']?.toString().trim();
    if (name != null && name.isNotEmpty) _appName = name;
    final tag = map['appTagline']?.toString().trim();
    if (tag != null && tag.isNotEmpty) _appTagline = tag;
    _customLogoUrl = map['customLogoUrl']?.toString();
    if (_customLogoUrl != null && _customLogoUrl!.trim().isEmpty) {
      _customLogoUrl = null;
    }
    if (map['primaryColorValue'] is int) {
      _primaryColorValue = map['primaryColorValue'] as int;
    }
    if (map['enableDarkMode'] is bool) {
      _enableDarkMode = map['enableDarkMode'] as bool;
    }
    if (map['announcementText'] != null) {
      _announcementText = map['announcementText'].toString();
    }
    if (map['enableResidencePrompt'] is bool) {
      _enableResidencePrompt = map['enableResidencePrompt'] as bool;
    }
    if (map['enableNewMemberAlerts'] is bool) {
      _enableNewMemberAlerts = map['enableNewMemberAlerts'] as bool;
      CommunityMembersRepository.alertsEnabled = _enableNewMemberAlerts;
    }
  }

  Map<String, dynamic> toMap() => {
        'appName': _appName,
        'appTagline': _appTagline,
        'customLogoUrl': _customLogoUrl,
        'primaryColorValue': _primaryColorValue,
        'enableDarkMode': _enableDarkMode,
        'announcementText': _announcementText,
        'enableResidencePrompt': _enableResidencePrompt,
        'enableNewMemberAlerts': _enableNewMemberAlerts,
        'updatedAt': DateTime.now().toIso8601String(),
      };

  Future<void> _saveLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(toMap()));
    } catch (_) {}
  }

  Future<void> updateConfig({
    String? appName,
    String? appTagline,
    String? customLogoUrl,
    bool clearCustomLogo = false,
    int? primaryColorValue,
    bool? enableDarkMode,
    String? announcementText,
    bool? enableResidencePrompt,
    bool? enableNewMemberAlerts,
  }) async {
    if (appName != null && appName.trim().isNotEmpty) _appName = appName.trim();
    if (appTagline != null && appTagline.trim().isNotEmpty) {
      _appTagline = appTagline.trim();
    }
    if (clearCustomLogo) {
      _customLogoUrl = null;
    } else if (customLogoUrl != null) {
      _customLogoUrl = customLogoUrl.trim().isEmpty ? null : customLogoUrl.trim();
    }
    if (primaryColorValue != null) _primaryColorValue = primaryColorValue;
    if (enableDarkMode != null) _enableDarkMode = enableDarkMode;
    if (announcementText != null) _announcementText = announcementText.trim();
    if (enableResidencePrompt != null) {
      _enableResidencePrompt = enableResidencePrompt;
    }
    if (enableNewMemberAlerts != null) {
      _enableNewMemberAlerts = enableNewMemberAlerts;
      CommunityMembersRepository.alertsEnabled = _enableNewMemberAlerts;
    }

    notifyListeners();
    await _saveLocal();

    if (FirebaseService.isConfigured) {
      try {
        await FirebaseFirestore.instance
            .collection(_collection)
            .doc(_docId)
            .set(toMap(), SetOptions(merge: true))
            .timeout(const Duration(seconds: 5));
      } catch (_) {}
    }
  }

  Future<void> resetDefaults() async {
    await updateConfig(
      appName: 'ToLate',
      appTagline: 'বাসা ভাড়া, মেস ও পারিবারিক হিসাব — এক অ্যাপে',
      clearCustomLogo: true,
      primaryColorValue: 0xFF006A4E,
      enableDarkMode: false,
      announcementText: '',
      enableResidencePrompt: true,
      enableNewMemberAlerts: true,
    );
  }
}
