import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/errors/app_error.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/push_notification_service.dart';
import '../models/interaction_models.dart';
import '../models/report_model.dart';

/// Lightweight chat target returned when starting a new conversation.
class ChatDirectoryUser {
  final String id;
  final String name;
  final String? roleLabel;
  final String? subtitle;

  const ChatDirectoryUser({
    required this.id,
    required this.name,
    this.roleLabel,
    this.subtitle,
  });
}

/// Repository for Inquiries, Viewing Requests, Real-Time Messenger/WhatsApp-style Chat, and Abuse Reports.
class InteractionRepository extends ChangeNotifier {
  static const String _convStorageKey = 'tolate_conversations_v1';
  static const String _msgStorageKey = 'tolate_messages_v1';

  final List<InquiryModel> _inquiries = [];
  final List<ViewingRequestModel> _viewingRequests = [];
  final List<ConversationModel> _conversations = [];
  final List<MessageModel> _messages = [];
  final List<ReportModel> _reports = [];

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _convSub;
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>> _msgSubs = {};
  String? _listeningUserId;

  InteractionRepository() {
    _loadPersistedChats();
  }

  List<InquiryModel> get inquiries => List.unmodifiable(_inquiries);
  List<ViewingRequestModel> get viewingRequests => List.unmodifiable(_viewingRequests);
  List<ConversationModel> get conversations => List.unmodifiable(_conversations);
  List<ReportModel> get reports => List.unmodifiable(_reports);

  @override
  void dispose() {
    _convSub?.cancel();
    for (final sub in _msgSubs.values) {
      sub.cancel();
    }
    _msgSubs.clear();
    super.dispose();
  }

  /// Starts real-time Firestore listeners for the signed-in user's conversations.
  void bindRealtimeUser(String? userId) {
    if (userId == null || userId.isEmpty || !FirebaseService.isConfigured) {
      return;
    }
    if (_listeningUserId == userId && _convSub != null) return;
    _listeningUserId = userId;
    _convSub?.cancel();

    try {
      _convSub = FirebaseFirestore.instance
          .collection('tolate_conversations')
          .where('participantUserIds', arrayContains: userId)
          .snapshots()
          .listen((snapshot) {
        bool changed = false;
        for (final doc in snapshot.docs) {
          try {
            final conv = ConversationModel.fromJson(doc.data());
            final idx = _conversations.indexWhere((c) => c.id == conv.id);
            if (idx == -1) {
              _conversations.add(conv);
              changed = true;
            } else if (!conv.lastMessageTime.isBefore(_conversations[idx].lastMessageTime)) {
              _conversations[idx] = conv;
              changed = true;
            }
          } catch (_) {}
        }
        if (changed) {
          _savePersistedChats();
          notifyListeners();
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  /// Starts a real-time Firestore listener for messages inside [conversationId].
  void listenToConversation(String conversationId) {
    if (!FirebaseService.isConfigured || _msgSubs.containsKey(conversationId)) return;
    try {
      _msgSubs[conversationId] = FirebaseFirestore.instance
          .collection('tolate_conversations')
          .doc(conversationId)
          .collection('messages')
          .orderBy('sentAt')
          .snapshots()
          .listen((snapshot) {
        bool changed = false;
        for (final doc in snapshot.docs) {
          try {
            final incoming = MessageModel.fromJson(doc.data());
            final idx = _messages.indexWhere((m) => m.id == incoming.id);
            if (idx == -1) {
              _messages.add(incoming);
              changed = true;
            } else if (_messages[idx].status != incoming.status ||
                _messages[idx].isRead != incoming.isRead ||
                _messages[idx].isDeleted != incoming.isDeleted) {
              _messages[idx] = incoming;
              changed = true;
            }
          } catch (_) {}
        }
        if (changed) {
          _savePersistedChats();
          notifyListeners();
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  Future<void> _loadPersistedChats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawConvs = prefs.getString(_convStorageKey);
      if (rawConvs != null && rawConvs.isNotEmpty) {
        final decoded = jsonDecode(rawConvs) as List<dynamic>;
        _conversations
          ..clear()
          ..addAll(
            decoded.map((e) => ConversationModel.fromJson(e as Map<String, dynamic>)),
          );
      }
      final rawMsgs = prefs.getString(_msgStorageKey);
      if (rawMsgs != null && rawMsgs.isNotEmpty) {
        final decoded = jsonDecode(rawMsgs) as List<dynamic>;
        _messages
          ..clear()
          ..addAll(
            decoded.map((e) => MessageModel.fromJson(e as Map<String, dynamic>)),
          );
      }
      notifyListeners();
    } catch (_) {
      // Safely ignore corrupted cache.
    }
  }

  Future<void> _savePersistedChats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _convStorageKey,
        jsonEncode(_conversations.map((c) => c.toJson()).toList()),
      );
      await prefs.setString(
        _msgStorageKey,
        jsonEncode(_messages.map((m) => m.toJson()).toList()),
      );
    } catch (_) {
      // Non-fatal persistence error.
    }
  }

  // ---------------------------------------------------------------------------
  // INQUIRIES
  // ---------------------------------------------------------------------------

  Future<InquiryModel> sendInquiry({
    required String listingId,
    required String listingTitle,
    required String senderUserId,
    required String senderName,
    required String recipientOwnerUserId,
    required String messageText,
    String preferredContactMethod = 'inApp',
  }) async {
    if (messageText.trim().isEmpty) {
      throw const ValidationError('অনুসন্ধান বার্তা লিখুন।');
    }

    final inquiry = InquiryModel(
      id: const Uuid().v4(),
      listingId: listingId,
      listingTitle: listingTitle,
      senderUserId: senderUserId,
      senderName: senderName,
      recipientOwnerUserId: recipientOwnerUserId,
      messageText: messageText.trim(),
      preferredContactMethod: preferredContactMethod,
      createdAt: DateTime.now(),
    );

    _inquiries.add(inquiry);
    notifyListeners();
    return inquiry;
  }

  List<InquiryModel> getInquiriesForUser(String userId) {
    return _inquiries
        .where((i) => i.senderUserId == userId || i.recipientOwnerUserId == userId)
        .toList();
  }

  // ---------------------------------------------------------------------------
  // VIEWING REQUESTS
  // ---------------------------------------------------------------------------

  Future<ViewingRequestModel> requestViewing({
    required String listingId,
    required String listingTitle,
    required String tenantUserId,
    required String tenantName,
    required String ownerUserId,
    required DateTime proposedDateTime,
    String? tenantNote,
  }) async {
    final request = ViewingRequestModel(
      id: const Uuid().v4(),
      listingId: listingId,
      listingTitle: listingTitle,
      tenantUserId: tenantUserId,
      tenantName: tenantName,
      ownerUserId: ownerUserId,
      proposedDateTime: proposedDateTime,
      status: ViewingRequestStatus.requested,
      tenantNote: tenantNote,
      createdAt: DateTime.now(),
    );

    _viewingRequests.add(request);
    notifyListeners();
    return request;
  }

  Future<void> updateViewingStatus({
    required String requestId,
    required ViewingRequestStatus newStatus,
    String? responseNote,
  }) async {
    final index = _viewingRequests.indexWhere((r) => r.id == requestId);
    if (index != -1) {
      final old = _viewingRequests[index];
      _viewingRequests[index] = ViewingRequestModel(
        id: old.id,
        listingId: old.listingId,
        listingTitle: old.listingTitle,
        tenantUserId: old.tenantUserId,
        tenantName: old.tenantName,
        ownerUserId: old.ownerUserId,
        proposedDateTime: old.proposedDateTime,
        alternativeDateTime: old.alternativeDateTime,
        status: newStatus,
        tenantNote: old.tenantNote,
        ownerResponseNote: responseNote ?? old.ownerResponseNote,
        createdAt: old.createdAt,
      );
      notifyListeners();
    }
  }

  List<ViewingRequestModel> getViewingRequestsForUser(String userId) {
    return _viewingRequests
        .where((v) => v.tenantUserId == userId || v.ownerUserId == userId)
        .toList();
  }

  // ---------------------------------------------------------------------------
  // DIRECT MESSAGING (Tenant ↔ Tenant & Tenant ↔ Owner)
  // ---------------------------------------------------------------------------

  List<ConversationModel> getConversationsForUser(String userId) {
    bindRealtimeUser(userId);
    final list = _conversations
        .where((c) => c.participantUserIds.contains(userId))
        .toList();
    list.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
    return list;
  }

  ConversationModel? getConversationById(String conversationId) {
    for (final c in _conversations) {
      if (c.id == conversationId) return c;
    }
    return null;
  }

  int getUnreadCountForConversation(String conversationId, String currentUserId) {
    return _messages
        .where((m) =>
            m.conversationId == conversationId &&
            m.senderUserId != currentUserId &&
            !m.isRead &&
            !m.isDeleted)
        .length;
  }

  int getTotalUnreadCount(String currentUserId) {
    final userConvIds = _conversations
        .where((c) => c.participantUserIds.contains(currentUserId))
        .map((c) => c.id)
        .toSet();
    return _messages
        .where((m) =>
            userConvIds.contains(m.conversationId) &&
            m.senderUserId != currentUserId &&
            !m.isRead &&
            !m.isDeleted)
        .length;
  }

  MessageModel? getLastMessageForConversation(String conversationId) {
    final list = getMessagesForConversation(conversationId);
    return list.isEmpty ? null : list.last;
  }

  /// Marks all incoming messages in [conversationId] as seen/read (blue double tick).
  Future<void> markConversationAsRead(String conversationId, String currentUserId) async {
    final now = DateTime.now();
    bool changed = false;
    final updatedIds = <String>[];

    for (int i = 0; i < _messages.length; i++) {
      final m = _messages[i];
      if (m.conversationId == conversationId &&
          m.senderUserId != currentUserId &&
          !m.isRead) {
        _messages[i] = m.copyWith(
          isRead: true,
          status: MessageDeliveryStatus.seen,
          readAt: now,
        );
        updatedIds.add(m.id);
        changed = true;
      }
    }

    if (changed) {
      notifyListeners();
      await _savePersistedChats();
      if (FirebaseService.isConfigured) {
        for (final id in updatedIds) {
          try {
            await FirebaseFirestore.instance
                .collection('tolate_conversations')
                .doc(conversationId)
                .collection('messages')
                .doc(id)
                .update({
              'isRead': true,
              'status': MessageDeliveryStatus.seen.name,
              'readAt': now.toIso8601String(),
            }).timeout(const Duration(seconds: 3));
          } catch (_) {}
        }
      }
    }
  }

  /// Fetches real registered users from Firestore so anyone can start a new chat.
  Future<List<ChatDirectoryUser>> fetchRegisteredUsersForChat(String currentUserId) async {
    if (!FirebaseService.isConfigured) return const [];
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .limit(40)
          .get()
          .timeout(const Duration(seconds: 5));
      final result = <ChatDirectoryUser>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        final uid = (data['id'] ?? doc.id).toString();
        if (uid == currentUserId) continue;
        final name = (data['displayName'] ?? data['email'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        final roles = (data['roles'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [];
        String? roleLabel;
        if (roles.contains('owner') || roles.contains('landlord')) {
          roleLabel = 'বাড়ির মালিক';
        } else if (roles.contains('messBoarder')) {
          roleLabel = 'মেস বর্ডার';
        } else if (roles.contains('tenant')) {
          roleLabel = 'ভাড়াটিয়া';
        }
        result.add(ChatDirectoryUser(
          id: uid,
          name: name,
          roleLabel: roleLabel,
          subtitle: data['email']?.toString(),
        ));
      }
      return result;
    } catch (_) {
      return const [];
    }
  }

  /// Starts or retrieves an existing direct chat between two users.
  Future<ConversationModel> startOrGetDirectConversation({
    required String currentUserId,
    required String currentUserName,
    required String otherUserId,
    required String otherUserName,
    required String listingId,
    required String listingTitle,
    bool isTenantToTenant = true,
  }) async {
    if (currentUserId == otherUserId) {
      throw const ValidationError('নিজের সাথে চ্যাট শুরু করা যাবে না।');
    }

    for (final c in _conversations) {
      final sameUsers = c.participantUserIds.contains(currentUserId) &&
          c.participantUserIds.contains(otherUserId);
      if (sameUsers && c.listingId == listingId) {
        return c;
      }
    }

    final sortedIds = [currentUserId, otherUserId]..sort();
    final deterministicId = listingId.isNotEmpty
        ? '${sortedIds.join('_')}_$listingId'
        : sortedIds.join('_');

    final conversation = ConversationModel(
      id: deterministicId,
      listingId: listingId,
      listingTitle: listingTitle,
      participantUserIds: [currentUserId, otherUserId],
      participantNames: {
        currentUserId: currentUserName,
        otherUserId: otherUserName,
      },
      isTenantToTenant: isTenantToTenant,
      lastMessageText: 'কথোপকথন শুরু হয়েছে',
      lastMessageTime: DateTime.now(),
    );

    _conversations.insert(0, conversation);
    notifyListeners();
    await _savePersistedChats();
    if (FirebaseService.isConfigured) {
      try {
        await FirebaseFirestore.instance
            .collection('tolate_conversations')
            .doc(conversation.id)
            .set(conversation.toJson(), SetOptions(merge: true))
            .timeout(const Duration(seconds: 4));
      } catch (_) {}
    }
    return conversation;
  }

  List<MessageModel> getMessagesForConversation(String conversationId) {
    final list = _messages.where((m) => m.conversationId == conversationId).toList();
    list.sort((a, b) => a.sentAt.compareTo(b.sentAt));
    return list;
  }

  Future<MessageModel> sendMessage({
    required String conversationId,
    required String senderUserId,
    required String senderName,
    required String content,
    String? replyToMessageId,
    String? replyToText,
    String? replyToSenderName,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      throw const ValidationError('বার্তা লিখুন।');
    }

    final now = DateTime.now();
    final msg = MessageModel(
      id: const Uuid().v4(),
      conversationId: conversationId,
      senderUserId: senderUserId,
      senderName: senderName,
      content: trimmed,
      isRead: false,
      status: MessageDeliveryStatus.sent,
      sentAt: now,
      replyToMessageId: replyToMessageId,
      replyToText: replyToText,
      replyToSenderName: replyToSenderName,
    );

    _messages.add(msg);

    final convIndex = _conversations.indexWhere((c) => c.id == conversationId);
    if (convIndex != -1) {
      final c = _conversations[convIndex];
      _conversations[convIndex] = ConversationModel(
        id: c.id,
        listingId: c.listingId,
        listingTitle: c.listingTitle,
        participantUserIds: c.participantUserIds,
        participantNames: c.participantNames,
        isTenantToTenant: c.isTenantToTenant,
        lastMessageText: trimmed,
        lastMessageTime: now,
      );
    }

    notifyListeners();

    // Mark delivered once persisted & synced to cloud
    final deliveredMsg = msg.copyWith(
      status: MessageDeliveryStatus.delivered,
      deliveredAt: DateTime.now(),
    );
    final msgIdx = _messages.indexWhere((m) => m.id == msg.id);
    if (msgIdx != -1) {
      _messages[msgIdx] = deliveredMsg;
    }

    await _savePersistedChats();

    if (FirebaseService.isConfigured) {
      try {
        final convRef = FirebaseFirestore.instance
            .collection('tolate_conversations')
            .doc(conversationId);
        await convRef
            .collection('messages')
            .doc(deliveredMsg.id)
            .set(deliveredMsg.toJson())
            .timeout(const Duration(seconds: 4));
        if (convIndex != -1) {
          final conv = _conversations[convIndex];
          await convRef
              .set(conv.toJson(), SetOptions(merge: true))
              .timeout(const Duration(seconds: 4));
          // Send real-time Facebook-style chat notification to the other participant
          final recipientId = conv.participantUserIds
              .firstWhere((id) => id != senderUserId, orElse: () => '');
          if (recipientId.isNotEmpty) {
            unawaited(
              PushNotificationService.sendCloudAlert(
                targetUserId: recipientId,
                titleBn: '📩 $senderName আপনাকে মেসেজ পাঠিয়েছেন',
                titleEn: '📩 New message from $senderName',
                bodyBn: content.trim(),
                bodyEn: content.trim(),
                category: 'chat',
                targetRoute: '/chat/$conversationId',
              ),
            );
          }
        }
      } catch (_) {}
    }

    notifyListeners();
    return deliveredMsg;
  }

  Future<void> deleteMessage(String messageId) async {
    final idx = _messages.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    final old = _messages[idx];
    final deleted = old.copyWith(
      isDeleted: true,
      content: 'এই বার্তাটি মুছে ফেলা হয়েছে',
    );
    _messages[idx] = deleted;
    notifyListeners();
    await _savePersistedChats();
    if (FirebaseService.isConfigured) {
      try {
        await FirebaseFirestore.instance
            .collection('tolate_conversations')
            .doc(old.conversationId)
            .collection('messages')
            .doc(old.id)
            .update({
          'isDeleted': true,
          'content': deleted.content,
        }).timeout(const Duration(seconds: 4));
      } catch (_) {}
    }
  }

  // ---------------------------------------------------------------------------
  // ABUSE & FRAUD REPORTS
  // ---------------------------------------------------------------------------

  Future<ReportModel> submitReport({
    required String reporterUserId,
    required String targetType,
    required String targetId,
    required ReportCategory category,
    required String description,
  }) async {
    if (description.trim().isEmpty) {
      throw const ValidationError('অভিযোগের বিবরণ দিন।');
    }

    final report = ReportModel(
      id: const Uuid().v4(),
      reporterUserId: reporterUserId,
      targetType: targetType,
      targetId: targetId,
      category: category,
      description: description.trim(),
      status: ReportStatus.pending,
      createdAt: DateTime.now(),
    );

    _reports.add(report);
    notifyListeners();
    return report;
  }

  Future<void> updateReportStatus(String reportId, ReportStatus newStatus) async {
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx == -1) return;
    final old = _reports[idx];
    _reports[idx] = ReportModel(
      id: old.id,
      reporterUserId: old.reporterUserId,
      targetType: old.targetType,
      targetId: old.targetId,
      category: old.category,
      description: old.description,
      status: newStatus,
      createdAt: old.createdAt,
    );
    notifyListeners();
  }
}
