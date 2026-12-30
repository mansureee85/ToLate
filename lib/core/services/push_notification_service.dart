import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../app/app_router.dart';
import '../../app/route_names.dart';
import 'firebase_service.dart';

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
  String? _boundUserId;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notifSub;
  final Set<String> _seenCloudAlertIds = {};
  bool _initialCloudLoadDone = false;

  static final FlutterLocalNotificationsPlugin _localNotifs =
      FlutterLocalNotificationsPlugin();
  static bool _localNotifsReady = false;

  PushNotificationService() {
    _load();
    _initLocalNotifications();
  }

  static Future<void> _initLocalNotifications() async {
    if (_localNotifsReady || kIsWeb) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await _localNotifs.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          final route = response.payload?.trim();
          if (route != null && route.startsWith('/')) {
            AppRouter.router.push(route);
          } else {
            AppRouter.router.push(RouteNames.inbox);
          }
        },
      );
      _localNotifsReady = true;
    } catch (_) {}
  }

  static Future<void> showDeviceNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (kIsWeb) return;
    try {
      await _initLocalNotifications();
      const androidDetails = AndroidNotificationDetails(
        'tolate_social_alerts',
        'ToLate Social & Chat Notifications',
        channelDescription: 'Likes, comments, messages, and property alerts',
        importance: Importance.high,
        priority: Priority.high,
      );
      const details = NotificationDetails(android: androidDetails);
      await _localNotifs.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (_) {}
  }

  /// Sends a real-time Facebook-style cloud notification to [targetUserId].
  static Future<void> sendCloudAlert({
    required String targetUserId,
    required String titleBn,
    required String titleEn,
    required String bodyBn,
    required String bodyEn,
    required String category,
    String? targetRoute,
  }) async {
    if (targetUserId.isEmpty || !FirebaseService.isConfigured) return;
    try {
      final firestore = FirebaseService.firestore;
      if (firestore == null) return;
      final id = const Uuid().v4();
      final alert = AppPushAlert(
        id: id,
        titleBn: titleBn,
        titleEn: titleEn,
        bodyBn: bodyBn,
        bodyEn: bodyEn,
        category: category,
        targetRoute: targetRoute,
        createdAt: DateTime.now(),
      );
      await firestore
          .collection('tolate_notifications')
          .doc(targetUserId)
          .collection('items')
          .doc(id)
          .set(alert.toJson())
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  /// Subscribes to real-time Facebook-style cloud notifications for [userId].
  void bindRealtimeUser(String? userId) {
    if (userId == null || userId.isEmpty || !FirebaseService.isConfigured) {
      return;
    }
    if (_boundUserId == userId && _notifSub != null) return;
    _boundUserId = userId;
    _notifSub?.cancel();
    _initialCloudLoadDone = false;

    try {
      final firestore = FirebaseService.firestore;
      if (firestore == null) return;
      _notifSub = firestore
          .collection('tolate_notifications')
          .doc(userId)
          .collection('items')
          .orderBy('createdAt', descending: true)
          .limit(35)
          .snapshots()
          .listen((snapshot) {
        bool changed = false;
        for (final doc in snapshot.docs) {
          try {
            final alert = AppPushAlert.fromJson(doc.data());
            final isBrandNew = _initialCloudLoadDone &&
                !_seenCloudAlertIds.contains(alert.id) &&
                !alert.isRead;
            _seenCloudAlertIds.add(alert.id);
            final idx = _alerts.indexWhere((a) => a.id == alert.id);
            if (idx == -1) {
              _alerts.add(alert);
              changed = true;
            } else {
              _alerts[idx] = alert;
            }
            if (isBrandNew) {
              showDeviceNotification(
                title: alert.titleBn,
                body: alert.bodyBn,
                payload: alert.targetRoute ??
                    (alert.category == 'chat' ? RouteNames.inbox : RouteNames.notifications),
              );
            }
          } catch (_) {}
        }
        _initialCloudLoadDone = true;
        if (changed) {
          _alerts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          _save();
          notifyListeners();
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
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
    if (_boundUserId != null && FirebaseService.isConfigured) {
      try {
        final firestore = FirebaseService.firestore;
        if (firestore != null) {
          final snap = await firestore
              .collection('tolate_notifications')
              .doc(_boundUserId)
              .collection('items')
              .where('isRead', isEqualTo: false)
              .get()
              .timeout(const Duration(seconds: 4));
          for (final d in snap.docs) {
            d.reference.update({'isRead': true}).catchError((_) {});
          }
        }
      } catch (_) {}
    }
  }
}
