/// Status of an in-app property viewing appointment.
enum ViewingRequestStatus {
  requested,
  accepted,
  alternativeProposed,
  declined,
  cancelled,
  completed,
  noShow;

  String get labelBn {
    switch (this) {
      case ViewingRequestStatus.requested:
        return 'অনুরোধ পাঠানো হয়েছে';
      case ViewingRequestStatus.accepted:
        return 'মালিক সম্মতি দিয়েছেন';
      case ViewingRequestStatus.alternativeProposed:
        return 'বিকল্প সময় প্রস্তাবিত';
      case ViewingRequestStatus.declined:
        return 'প্রত্যাখ্যাত';
      case ViewingRequestStatus.cancelled:
        return 'বাতিলকৃত';
      case ViewingRequestStatus.completed:
        return 'পরিদর্শন সম্পন্ন';
      case ViewingRequestStatus.noShow:
        return 'উপস্থিত হননি';
    }
  }
}

/// Viewing request booking between tenant and owner.
class ViewingRequestModel {
  final String id;
  final String listingId;
  final String listingTitle;
  final String tenantUserId;
  final String tenantName;
  final String ownerUserId;
  final DateTime proposedDateTime;
  final DateTime? alternativeDateTime;
  final ViewingRequestStatus status;
  final String? tenantNote;
  final String? ownerResponseNote;
  final DateTime createdAt;

  const ViewingRequestModel({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.tenantUserId,
    required this.tenantName,
    required this.ownerUserId,
    required this.proposedDateTime,
    this.alternativeDateTime,
    this.status = ViewingRequestStatus.requested,
    this.tenantNote,
    this.ownerResponseNote,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'listingId': listingId,
        'listingTitle': listingTitle,
        'tenantUserId': tenantUserId,
        'tenantName': tenantName,
        'ownerUserId': ownerUserId,
        'proposedDateTime': proposedDateTime.toIso8601String(),
        'alternativeDateTime': alternativeDateTime?.toIso8601String(),
        'status': status.name,
        'tenantNote': tenantNote,
        'ownerResponseNote': ownerResponseNote,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ViewingRequestModel.fromJson(Map<String, dynamic> json) =>
      ViewingRequestModel(
        id: json['id'] as String,
        listingId: json['listingId'] as String,
        listingTitle: json['listingTitle'] as String,
        tenantUserId: json['tenantUserId'] as String,
        tenantName: json['tenantName'] as String,
        ownerUserId: json['ownerUserId'] as String,
        proposedDateTime: DateTime.parse(json['proposedDateTime'] as String),
        alternativeDateTime: json['alternativeDateTime'] != null
            ? DateTime.parse(json['alternativeDateTime'] as String)
            : null,
        status: ViewingRequestStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => ViewingRequestStatus.requested,
        ),
        tenantNote: json['tenantNote'] as String?,
        ownerResponseNote: json['ownerResponseNote'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// Inquiry sent by an interested user about a property listing.
class InquiryModel {
  final String id;
  final String listingId;
  final String listingTitle;
  final String senderUserId;
  final String senderName;
  final String recipientOwnerUserId;
  final String messageText;
  final String preferredContactMethod; // inApp, phone, whatsapp
  final bool isAnswered;
  final DateTime createdAt;

  const InquiryModel({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.senderUserId,
    required this.senderName,
    required this.recipientOwnerUserId,
    required this.messageText,
    this.preferredContactMethod = 'inApp',
    this.isAnswered = false,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'listingId': listingId,
        'listingTitle': listingTitle,
        'senderUserId': senderUserId,
        'senderName': senderName,
        'recipientOwnerUserId': recipientOwnerUserId,
        'messageText': messageText,
        'preferredContactMethod': preferredContactMethod,
        'isAnswered': isAnswered,
        'createdAt': createdAt.toIso8601String(),
      };

  factory InquiryModel.fromJson(Map<String, dynamic> json) => InquiryModel(
        id: json['id'] as String,
        listingId: json['listingId'] as String,
        listingTitle: json['listingTitle'] as String,
        senderUserId: json['senderUserId'] as String,
        senderName: json['senderName'] as String,
        recipientOwnerUserId: json['recipientOwnerUserId'] as String,
        messageText: json['messageText'] as String,
        preferredContactMethod:
            json['preferredContactMethod'] as String? ?? 'inApp',
        isAnswered: json['isAnswered'] as bool? ?? false,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// Delivery & read receipt status for WhatsApp/Messenger-style chat bubbles.
enum MessageDeliveryStatus {
  sending,
  sent,
  delivered,
  seen;

  String get labelBn {
    switch (this) {
      case MessageDeliveryStatus.sending:
        return 'পাঠানো হচ্ছে...';
      case MessageDeliveryStatus.sent:
        return 'পাঠানো হয়েছে';
      case MessageDeliveryStatus.delivered:
        return 'ডেলিভারি হয়েছে';
      case MessageDeliveryStatus.seen:
        return 'দেখেছেন';
    }
  }
}

/// Real-time chat message within a conversation.
class MessageModel {
  final String id;
  final String conversationId;
  final String senderUserId;
  final String senderName;
  final String content;
  final bool isRead;
  final MessageDeliveryStatus status;
  final DateTime sentAt;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final String? replyToMessageId;
  final String? replyToText;
  final String? replyToSenderName;
  final bool isDeleted;

  const MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderUserId,
    required this.senderName,
    required this.content,
    this.isRead = false,
    this.status = MessageDeliveryStatus.delivered,
    required this.sentAt,
    this.deliveredAt,
    this.readAt,
    this.replyToMessageId,
    this.replyToText,
    this.replyToSenderName,
    this.isDeleted = false,
  });

  MessageModel copyWith({
    String? content,
    bool? isRead,
    MessageDeliveryStatus? status,
    DateTime? deliveredAt,
    DateTime? readAt,
    bool? isDeleted,
  }) {
    return MessageModel(
      id: id,
      conversationId: conversationId,
      senderUserId: senderUserId,
      senderName: senderName,
      content: content ?? this.content,
      isRead: isRead ?? this.isRead,
      status: status ?? this.status,
      sentAt: sentAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
      replyToMessageId: replyToMessageId,
      replyToText: replyToText,
      replyToSenderName: replyToSenderName,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'conversationId': conversationId,
        'senderUserId': senderUserId,
        'senderName': senderName,
        'content': content,
        'isRead': isRead,
        'status': status.name,
        'sentAt': sentAt.toIso8601String(),
        'deliveredAt': deliveredAt?.toIso8601String(),
        'readAt': readAt?.toIso8601String(),
        'replyToMessageId': replyToMessageId,
        'replyToText': replyToText,
        'replyToSenderName': replyToSenderName,
        'isDeleted': isDeleted,
      };

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    final isRead = json['isRead'] as bool? ?? false;
    final rawStatus = json['status'] as String?;
    final parsedStatus = rawStatus != null
        ? MessageDeliveryStatus.values.firstWhere(
            (e) => e.name == rawStatus,
            orElse: () => isRead
                ? MessageDeliveryStatus.seen
                : MessageDeliveryStatus.delivered,
          )
        : (isRead
            ? MessageDeliveryStatus.seen
            : MessageDeliveryStatus.delivered);
    return MessageModel(
      id: json['id'] as String,
      conversationId: json['conversationId'] as String,
      senderUserId: json['senderUserId'] as String,
      senderName: json['senderName'] as String,
      content: json['content'] as String,
      isRead: isRead || parsedStatus == MessageDeliveryStatus.seen,
      status: parsedStatus,
      sentAt: DateTime.parse(json['sentAt'] as String),
      deliveredAt: json['deliveredAt'] != null
          ? DateTime.tryParse(json['deliveredAt'] as String)
          : null,
      readAt: json['readAt'] != null
          ? DateTime.tryParse(json['readAt'] as String)
          : null,
      replyToMessageId: json['replyToMessageId'] as String?,
      replyToText: json['replyToText'] as String?,
      replyToSenderName: json['replyToSenderName'] as String?,
      isDeleted: json['isDeleted'] as bool? ?? false,
    );
  }
}

/// Conversation channel linked to a listing between two parties
/// (either Tenant ↔ Tenant or Tenant ↔ Owner).
class ConversationModel {
  final String id;
  final String listingId;
  final String listingTitle;
  final List<String> participantUserIds;
  final Map<String, String> participantNames;
  final bool isTenantToTenant;
  final String lastMessageText;
  final DateTime lastMessageTime;
  final int unreadCount;

  const ConversationModel({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.participantUserIds,
    this.participantNames = const {},
    this.isTenantToTenant = false,
    required this.lastMessageText,
    required this.lastMessageTime,
    this.unreadCount = 0,
  });

  String otherParticipantName(String currentUserId) {
    for (final uid in participantUserIds) {
      if (uid != currentUserId) {
        final name = participantNames[uid];
        if (name != null && name.trim().isNotEmpty) return name.trim();
      }
    }
    return isTenantToTenant ? 'ভাড়াটিয়া' : 'ব্যবহারকারী';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'listingId': listingId,
        'listingTitle': listingTitle,
        'participantUserIds': participantUserIds,
        'participantNames': participantNames,
        'isTenantToTenant': isTenantToTenant,
        'lastMessageText': lastMessageText,
        'lastMessageTime': lastMessageTime.toIso8601String(),
        'unreadCount': unreadCount,
      };

  factory ConversationModel.fromJson(Map<String, dynamic> json) =>
      ConversationModel(
        id: json['id'] as String,
        listingId: json['listingId'] as String,
        listingTitle: json['listingTitle'] as String,
        participantUserIds: (json['participantUserIds'] as List<dynamic>)
            .map((e) => e.toString())
            .toList(),
        participantNames: (json['participantNames'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v.toString())) ??
            const {},
        isTenantToTenant: json['isTenantToTenant'] as bool? ?? false,
        lastMessageText: json['lastMessageText'] as String,
        lastMessageTime: DateTime.parse(json['lastMessageTime'] as String),
        unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      );
}

