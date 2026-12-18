import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/errors/app_error.dart';
import '../models/interaction_models.dart';
import '../models/report_model.dart';

/// Repository for Inquiries, Viewing Requests, Tenant/Owner Chat Messages, and Abuse Reports.
class InteractionRepository extends ChangeNotifier {
  static const String _convStorageKey = 'tolate_conversations_v1';
  static const String _msgStorageKey = 'tolate_messages_v1';

  final List<InquiryModel> _inquiries = [];
  final List<ViewingRequestModel> _viewingRequests = [];
  final List<ConversationModel> _conversations = [];
  final List<MessageModel> _messages = [];
  final List<ReportModel> _reports = [];

  InteractionRepository() {
    _loadPersistedChats();
  }

  List<InquiryModel> get inquiries => List.unmodifiable(_inquiries);
  List<ViewingRequestModel> get viewingRequests => List.unmodifiable(_viewingRequests);
  List<ConversationModel> get conversations => List.unmodifiable(_conversations);
  List<ReportModel> get reports => List.unmodifiable(_reports);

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

  /// Starts or retrieves an existing direct chat between two users
  /// (e.g. one tenant messaging another verified tenant for house/area info).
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

    final conversation = ConversationModel(
      id: const Uuid().v4(),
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
    return conversation;
  }

  List<MessageModel> getMessagesForConversation(String conversationId) {
    return _messages.where((m) => m.conversationId == conversationId).toList();
  }

  Future<MessageModel> sendMessage({
    required String conversationId,
    required String senderUserId,
    required String senderName,
    required String content,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      throw const ValidationError('বার্তা লিখুন।');
    }

    final msg = MessageModel(
      id: const Uuid().v4(),
      conversationId: conversationId,
      senderUserId: senderUserId,
      senderName: senderName,
      content: trimmed,
      sentAt: DateTime.now(),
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
        lastMessageTime: DateTime.now(),
      );
    }

    notifyListeners();
    await _savePersistedChats();
    return msg;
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
}
