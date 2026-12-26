import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/firebase_service.dart';
import '../models/user_model.dart';

/// Broadcast event whenever a new Tenant, Landlord, or Member joins ToLate.
class NewMemberJoinEvent {
  final String id;
  final String userId;
  final String displayName;
  final String roleLabelBn;
  final String? photoUrl;
  final DateTime createdAt;

  const NewMemberJoinEvent({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.roleLabelBn,
    this.photoUrl,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'displayName': displayName,
        'roleLabelBn': roleLabelBn,
        'photoUrl': photoUrl,
        'createdAt': createdAt.toIso8601String(),
      };

  factory NewMemberJoinEvent.fromJson(Map<String, dynamic> json) =>
      NewMemberJoinEvent(
        id: (json['id'] ?? '').toString(),
        userId: (json['userId'] ?? '').toString(),
        displayName: (json['displayName'] ?? 'নতুন সদস্য').toString(),
        roleLabelBn: (json['roleLabelBn'] ?? 'সদস্য').toString(),
        photoUrl: json['photoUrl'] as String?,
        createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
            DateTime.now(),
      );
}

/// Manages real-time member directory, public profile lookup, and
/// live "New Member Joined" broadcast notifications across all users.
class CommunityMembersRepository extends ChangeNotifier {
  static const String _eventsCollection = 'tolate_community_events';
  static const String _prefLastSeenEventKey = 'tolate_last_seen_member_event_iso';

  final List<UserModel> _members = [];
  final List<NewMemberJoinEvent> _joinEvents = [];
  String? _lastSyncError;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _eventsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _usersSub;
  String? _activeUserId;
  DateTime _lastSeenEventAt = DateTime.now();
  bool _initialEventsLoaded = false;

  static final FlutterLocalNotificationsPlugin _notifPlugin =
      FlutterLocalNotificationsPlugin();
  static bool _notifReady = false;
  static bool alertsEnabled = true;

  List<UserModel> get members => List.unmodifiable(_members);
  List<NewMemberJoinEvent> get joinEvents => List.unmodifiable(_joinEvents);
  String? get lastSyncError => _lastSyncError;

  @override
  void dispose() {
    _eventsSub?.cancel();
    _usersSub?.cancel();
    super.dispose();
  }

  /// Starts real-time Firestore listeners for registered members and new-member join alerts.
  Future<void> startListening(String? currentUserId) async {
    _activeUserId = currentUserId;
    if (!FirebaseService.isConfigured) return;

    final prefs = await SharedPreferences.getInstance();
    final savedIso = prefs.getString(_prefLastSeenEventKey);
    if (savedIso != null) {
      _lastSeenEventAt = DateTime.tryParse(savedIso) ?? DateTime.now();
    }

    if (_eventsSub == null) {
      try {
        _eventsSub = FirebaseFirestore.instance
            .collection(_eventsCollection)
            .orderBy('createdAt', descending: true)
            .limit(30)
            .snapshots()
            .listen((snap) {
          final parsed = <NewMemberJoinEvent>[];
          for (final doc in snap.docs) {
            try {
              parsed.add(NewMemberJoinEvent.fromJson(doc.data()));
            } catch (_) {}
          }

          if (_initialEventsLoaded && parsed.isNotEmpty) {
            for (final ev in parsed) {
              final alreadyKnown = _joinEvents.any((e) => e.id == ev.id);
              if (!alreadyKnown &&
                  ev.userId != _activeUserId &&
                  ev.createdAt.isAfter(_lastSeenEventAt)) {
                _showLocalJoinNotification(ev);
              }
            }
          }

          _joinEvents
            ..clear()
            ..addAll(parsed);
          _initialEventsLoaded = true;
          notifyListeners();
        }, onError: (_) {});
      } catch (_) {}
    }

    if (_usersSub == null) {
      try {
        _usersSub = FirebaseFirestore.instance
            .collection('users')
            .limit(100)
            .snapshots()
            .listen((snap) {
          final parsed = <UserModel>[];
          for (final doc in snap.docs) {
            try {
              final data = doc.data();
              if ((data['id'] ?? '').toString().isEmpty) {
                data['id'] = doc.id;
              }
              parsed.add(UserModel.fromJson(data));
            } catch (_) {}
          }
          _members
            ..clear()
            ..addAll(parsed);
          notifyListeners();
        }, onError: (_) {});
      } catch (_) {}
    }
  }

  int getUnreadJoinEventCount(String currentUserId) {
    return _joinEvents
        .where((e) =>
            e.userId != currentUserId && e.createdAt.isAfter(_lastSeenEventAt))
        .length;
  }

  Future<void> markJoinEventsRead() async {
    _lastSeenEventAt = DateTime.now();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefLastSeenEventKey, _lastSeenEventAt.toIso8601String());
    } catch (_) {}
  }

  /// Forces an immediate one-shot Firestore fetch of all registered users
  /// (and restarts the live snapshot stream if needed).
  Future<void> refreshMembersNow({String? currentUserId}) async {
    if (currentUserId != null) _activeUserId = currentUserId;
    if (!FirebaseService.isConfigured) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .limit(200)
          .get()
          .timeout(const Duration(seconds: 8));
      final parsed = <UserModel>[];
      for (final doc in snap.docs) {
        try {
          final data = Map<String, dynamic>.from(doc.data());
          if ((data['id'] ?? '').toString().isEmpty) {
            data['id'] = doc.id;
          }
          parsed.add(UserModel.fromJson(data));
        } catch (_) {}
      }
      _members
        ..clear()
        ..addAll(parsed);
      _lastSyncError = null;
      notifyListeners();
    } catch (e) {
      _lastSyncError = e.toString();
      notifyListeners();
    }
    await startListening(_activeUserId);
  }

  /// Fetches any user's public profile by ID (from live cache or Firestore).
  Future<UserModel?> fetchUserProfile(String userId) async {
    for (final m in _members) {
      if (m.id == userId) return m;
    }
    if (!FirebaseService.isConfigured) return null;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 8));
      if (doc.exists && doc.data() != null) {
        final data = Map<String, dynamic>.from(doc.data()!);
        if ((data['id'] ?? '').toString().isEmpty) data['id'] = doc.id;
        return UserModel.fromJson(data);
      }
    } catch (_) {}
    return null;
  }

  /// Broadcasts a new-member join event to Firestore so all other users get notified.
  static Future<void> publishNewMemberEvent(UserModel user) async {
    if (!FirebaseService.isConfigured) return;
    if (user.id.startsWith('admin_')) return;
    try {
      final roleLabel = user.roles.isNotEmpty
          ? user.roles.map((r) => r.labelBn).join(', ')
          : 'সদস্য';
      final event = NewMemberJoinEvent(
        id: 'join_${user.id}',
        userId: user.id,
        displayName: (user.displayName ?? 'নতুন সদস্য').trim(),
        roleLabelBn: roleLabel,
        photoUrl: (user.profilePhotoUrl != null &&
                !user.profilePhotoUrl!.startsWith('data:'))
            ? user.profilePhotoUrl
            : null,
        createdAt: DateTime.now(),
      );
      await FirebaseFirestore.instance
          .collection(_eventsCollection)
          .doc(event.id)
          .set(event.toJson(), SetOptions(merge: true))
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
  }

  static Future<void> _showLocalJoinNotification(NewMemberJoinEvent ev) async {
    if (!alertsEnabled) return;
    try {
      if (!_notifReady) {
        const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
        await _notifPlugin.initialize(
          settings: const InitializationSettings(android: androidInit),
        );
        _notifReady = true;
      }
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'tolate_new_member_channel',
          'নতুন সদস্য নোটিফিকেশন',
          channelDescription: 'নতুন ভাড়াটিয়া, মালিক বা সদস্য যোগ হলে নোটিফিকেশন',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _notifPlugin.show(
        id: ev.userId.hashCode.abs() % 100000,
        title: 'নতুন সদস্য যুক্ত হয়েছেন! 🎉',
        body: '${ev.displayName} (${ev.roleLabelBn}) ToLate-এ যোগ দিয়েছেন। প্রোফাইল দেখতে ট্যাপ করুন।',
        notificationDetails: details,
      );
    } catch (_) {}
  }
}
