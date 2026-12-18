import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Represents a local or FCM push notification item for ToLate Bangladesh.
class AppPushAlert {
  final String id;
  final String titleBn;
  final String titleEn;
  final String bodyBn;
  final String bodyEn;
  final String category; // chat, tenancy, search_alert, availability_reminder
  final String? targetRoute;
  final DateTime createdAt;
  final bool isRead;

  const AppPushAlert({
    required this.id,
    required this.titleBn,
    required this.titleEn,
    required this.bodyBn,
    required this.bodyEn,
    required this.category,
    this.targetRoute,
    required this.createdAt,
    this.isRead = false,
  });

  AppPushAlert copyWith({bool? isRead}) => AppPushAlert(
        id: id,
        titleBn: titleBn,
        titleEn: titleEn,
        bodyBn: bodyBn,
        bodyEn: bodyEn,
        category: category,
        targetRoute: targetRoute,
        createdAt: createdAt,
        isRead: isRead ?? this.isRead,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleBn': titleBn,
        'titleEn': titleEn,
        'bodyBn': bodyBn,
        'bodyEn': bodyEn,
        'category': category,
        'targetRoute': targetRoute,
        'createdAt': createdAt.toIso8601String(),
        'isRead': isRead,
      };

  factory AppPushAlert.fromJson(Map<String, dynamic> json) => AppPushAlert(
        id: json['id'] as String? ?? '',
        titleBn: json['titleBn'] as String? ?? '',
        titleEn: json['titleEn'] as String? ?? '',
        bodyBn: json['bodyBn'] as String? ?? '',
        bodyEn: json['bodyEn'] as String? ?? '',
        category: json['category'] as String? ?? 'general',
        targetRoute: json['targetRoute'] as String?,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        isRead: json['isRead'] as bool? ?? false,
      );
}

/// Push Notification & FCM-ready Topic Manager for ToLate Bangladesh.
/// Manages subscribed alert topics, device token registration, and local alert inbox.
class PushNotificationService extends ChangeNotifier {
  static const String _alertsKey = 'tolate_push_alerts_v1';
  static const String _topicsKey = 'tolate_push_topics_v1';

  final List<AppPushAlert> _alerts = [];
  final Set<String> _subscribedTopics = {'all_users'};
  bool _pushPermissionGranted = true;

  PushNotificationService() {
    _load();
  }

  List<AppPushAlert> get alerts => List.unmodifiable(_alerts);
  Set<String> get subscribedTopics => Set.unmodifiable(_subscribedTopics);
  bool get pushPermissionGranted => _pushPermissionGranted;
  int get unreadCount => _alerts.where((a) => !a.isRead).length;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_alertsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _alerts
          ..clear()
          ..addAll(decoded.map((e) => AppPushAlert.fromJson(e as Map<String, dynamic>)));
      }
      final topics = prefs.getStringList(_topicsKey);
      if (topics != null && topics.isNotEmpty) {
        _subscribedTopics
          ..clear()
          ..addAll(topics);
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _alertsKey,
        jsonEncode(_alerts.take(50).map((e) => e.toJson()).toList()),
      );
      await prefs.setStringList(_topicsKey, _subscribedTopics.toList());
    } catch (_) {}
  }

  /// Subscribe to an area or feature push topic (e.g., `area_rajshahi`, `chat_alerts`).
  Future<void> subscribeToTopic(String topic) async {
    final normalized = topic.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]+'), '_');
    if (normalized.isEmpty) return;
    _subscribedTopics.add(normalized);
    notifyListeners();
    await _save();
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    _subscribedTopics.remove(topic);
    notifyListeners();
    await _save();
  }

  void setPermissionGranted(bool granted) {
    _pushPermissionGranted = granted;
    notifyListeners();
  }

  /// Dispatches a local/in-app push notification alert (bridged to FCM when enabled).
  Future<AppPushAlert> pushAlert({
    required String titleBn,
    required String titleEn,
    required String bodyBn,
    required String bodyEn,
    required String category,
    String? targetRoute,
  }) async {
    final alert = AppPushAlert(
      id: const Uuid().v4(),
      titleBn: titleBn,
      titleEn: titleEn,
      bodyBn: bodyBn,
      bodyEn: bodyEn,
      category: category,
      targetRoute: targetRoute,
      createdAt: DateTime.now(),
    );
    _alerts.insert(0, alert);
    notifyListeners();
    await _save();
    return alert;
  }

  Future<void> markAllRead() async {
    for (var i = 0; i < _alerts.length; i++) {
      _alerts[i] = _alerts[i].copyWith(isRead: true);
    }
    notifyListeners();
    await _save();
  }
}
