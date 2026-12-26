import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists user language and notification preferences across app restarts.
class SettingsPreferencesService extends ChangeNotifier {
  static const String _keyLang = 'pref_app_language';
  static const String _keyNotifyTenancy = 'pref_notify_tenancy_messages';
  static const String _keyNotifyAlerts = 'pref_notify_search_alerts';
  static const String _keyNotifyListings = 'pref_notify_listing_updates';
  static const String _keyNotifyResidence = 'pref_notify_residence_reminder';
  static const String _keyMessMode = 'pref_is_mess_boarder_mode';
  static const String _keyDarkMode = 'pref_user_dark_mode';

  String _languageCode = 'bn';
  bool _notifyTenancyAndMessages = true;
  bool _notifySearchAlerts = true;
  bool _notifyListingUpdates = true;
  bool _notifyResidenceReminder = true;
  bool _isMessMode = false; // false = Family Finance, true = Mess Meal Manager
  bool _isDarkMode = false;

  String get languageCode => _languageCode;
  Locale get locale =>
      _languageCode == 'en' ? const Locale('en', 'US') : const Locale('bn', 'BD');
  String get languageDisplayName =>
      _languageCode == 'en' ? 'English' : 'বাংলা (Bangla)';

  bool get notifyTenancyAndMessages => _notifyTenancyAndMessages;
  bool get notifySearchAlerts => _notifySearchAlerts;
  bool get notifyListingUpdates => _notifyListingUpdates;
  bool get notifyResidenceReminder => _notifyResidenceReminder;
  bool get isMessMode => _isMessMode;
  bool get isDarkMode => _isDarkMode;

  int get activeNotificationCount =>
      (_notifyTenancyAndMessages ? 1 : 0) +
      (_notifySearchAlerts ? 1 : 0) +
      (_notifyListingUpdates ? 1 : 0) +
      (_notifyResidenceReminder ? 1 : 0);

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _languageCode = prefs.getString(_keyLang) ?? 'bn';
      _notifyTenancyAndMessages = prefs.getBool(_keyNotifyTenancy) ?? true;
      _notifySearchAlerts = prefs.getBool(_keyNotifyAlerts) ?? true;
      _notifyListingUpdates = prefs.getBool(_keyNotifyListings) ?? true;
      _notifyResidenceReminder = prefs.getBool(_keyNotifyResidence) ?? true;
      _isMessMode = prefs.getBool(_keyMessMode) ?? false;
      _isDarkMode = prefs.getBool(_keyDarkMode) ?? false;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setMessMode(bool value) async {
    _isMessMode = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyMessMode, _isMessMode);
    } catch (_) {}
  }

  Future<void> setDarkMode(bool value) async {
    _isDarkMode = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyDarkMode, _isDarkMode);
    } catch (_) {}
  }

  Future<void> setLanguage(String code) async {
    _languageCode = (code == 'en') ? 'en' : 'bn';
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyLang, _languageCode);
    } catch (_) {}
  }

  Future<void> updateNotifications({
    bool? tenancyAndMessages,
    bool? searchAlerts,
    bool? listingUpdates,
    bool? residenceReminder,
  }) async {
    if (tenancyAndMessages != null) {
      _notifyTenancyAndMessages = tenancyAndMessages;
    }
    if (searchAlerts != null) _notifySearchAlerts = searchAlerts;
    if (listingUpdates != null) _notifyListingUpdates = listingUpdates;
    if (residenceReminder != null) _notifyResidenceReminder = residenceReminder;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyNotifyTenancy, _notifyTenancyAndMessages);
      await prefs.setBool(_keyNotifyAlerts, _notifySearchAlerts);
      await prefs.setBool(_keyNotifyListings, _notifyListingUpdates);
      await prefs.setBool(_keyNotifyResidence, _notifyResidenceReminder);
    } catch (_) {}
  }
}
