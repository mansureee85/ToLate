import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/models/interaction_models.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/community_members_repository.dart';
import '../../../data/repositories/interaction_repository.dart';
import '../../../data/repositories/property_repository.dart';

/// Messenger + WhatsApp hybrid 1-on-1 Chat Screen with:
/// - Real-time Firestore + local persistence
/// - Distinct outgoing (emerald gradient) vs incoming (white card) bubbles
/// - Delivery & read receipts (✓ Sent, ✓✓ Delivered, blue ✓✓ Seen + timestamp)
/// - Date separators, Reply quote preview, Copy & Delete actions, Quick replies & Voice input
class ChatScreen extends StatefulWidget {
  final String conversationId;

  const ChatScreen({super.key, required this.conversationId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  MessageModel? _replyingTo;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _msgCtrl.addListener(() {
      final nonEmpty = _msgCtrl.text.trim().isNotEmpty;
      if (nonEmpty != _hasText) {
        setState(() => _hasText = nonEmpty);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final repo = context.read<InteractionRepository>();
      repo.listenToConversation(widget.conversationId);
      final user = context.read<AuthRepository>().currentUser;
      if (user != null) {
        repo.markConversationAsRead(widget.conversationId, user.id);
      }
      _scrollToBottom(animated: false);
    });
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animated = true}) {
    if (!_scrollCtrl.hasClients) return;
    final target = _scrollCtrl.position.maxScrollExtent + 100;
    if (animated) {
      _scrollCtrl.animateTo(
        target,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    } else {
      _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
    }
  }

  Future<void> _send([String? overrideText]) async {
    final text = (overrideText ?? _msgCtrl.text).trim();
    if (text.isEmpty) return;

    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return;

    final reply = _replyingTo;
    if (overrideText == null) _msgCtrl.clear();
    setState(() => _replyingTo = null);

    await context.read<InteractionRepository>().sendMessage(
          conversationId: widget.conversationId,
          senderUserId: user.id,
          senderName: user.displayName ?? 'ব্যবহারকারী',
          content: text,
          replyToMessageId: reply?.id,
          replyToText: reply?.content,
          replyToSenderName: reply?.senderName,
        );

    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    }
  }

  String _formatClock(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ampm';
  }

  String _formatDateAndClock(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final now = DateTime.now();
    final yearPart = dt.year != now.year ? ' ${dt.year % 100}' : '';
    return '${dt.day} ${months[dt.month - 1]}$yearPart • ${_formatClock(dt)}';
  }

  String _formatDateHeader(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(msgDay).inDays;
    if (diff == 0) return context.tr('আজ', 'Today');
    if (diff == 1) return context.tr('গতকাল', 'Yesterday');
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _showMessageActions(MessageModel msg, bool isMe) {
    if (msg.isDeleted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4)),
            ),
            ListTile(
              leading: const Icon(Icons.reply_rounded, color: AppColors.primary),
              title: Text(context.tr('উত্তর দিন (Reply)', 'Reply')),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _replyingTo = msg);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded, color: Colors.blueGrey),
              title: Text(context.tr('কপি করুন', 'Copy text')),
              onTap: () {
                Clipboard.setData(ClipboardData(text: msg.content));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(context.trRead('মেসেজ কপি করা হয়েছে', 'Message copied'))),
                );
              },
            ),
            if (isMe)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                title: Text(context.tr('মেসেজ মুছে ফেলুন', 'Delete message')),
                onTap: () async {
                  Navigator.pop(ctx);
                  await context.read<InteractionRepository>().deleteMessage(msg.id);
                },
              ),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded, color: AppColors.primary),
              title: Text(
                isMe
                    ? '${context.tr('স্ট্যাটাস', 'Status')}: ${msg.status.labelBn} • ${_formatClock(msg.readAt ?? msg.deliveredAt ?? msg.sentAt)}'
                    : '${context.tr('সময়', 'Received')}: ${_formatClock(msg.sentAt)}',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthRepository>().currentUser;
    final repo = context.watch<InteractionRepository>();
    final conversation = repo.getConversationById(widget.conversationId);
    final messages = repo.getMessagesForConversation(widget.conversationId);

    // Keep marking incoming messages as seen while screen is open
    if (user != null && messages.any((m) => m.senderUserId != user.id && !m.isRead)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) repo.markConversationAsRead(widget.conversationId, user.id);
      });
    }

    final otherName = conversation != null && user != null
        ? conversation.otherParticipantName(user.id)
        : context.tr('মেসেজ', 'Messages');
    final otherUserId = conversation != null && user != null
        ? conversation.participantUserIds
            .firstWhere((id) => id != user.id, orElse: () => '')
        : '';
    final members = context.watch<CommunityMembersRepository>().members;
    String? otherPhotoUrl;
    for (final m in members) {
      if (m.id == otherUserId) {
        otherPhotoUrl = m.profilePhotoUrl;
        break;
      }
    }
    final otherAvatarImg = AppImageHelper.provider(otherPhotoUrl);
    final initial = otherName.isNotEmpty ? otherName[0].toUpperCase() : 'U';

    // Determine role-aware quick reply suggestions (Landlord vs Tenant on House Wanted vs Rental)
    final linkedListing = (conversation != null && conversation.listingId.isNotEmpty)
        ? context.watch<PropertyRepository>().getListingById(conversation.listingId)
        : null;
    final isHouseWantedPost =
        linkedListing?.propertyIntent == PropertyIntent.houseWanted ||
        (conversation?.listingTitle.contains('বাসা চাই') ?? false);
    final viewerIsOwnerOrAgent = user != null &&
        (user.roles.contains(UserRole.owner) ||
            user.roles.contains(UserRole.landlord) ||
            user.roles.contains(UserRole.agent));
    final bool isDirectChatWithoutListing =
        linkedListing == null && !isHouseWantedPost;
    final List<String> quickPrompts = isDirectChatWithoutListing
        ? const [
            'আসসালামু আলাইকুম, কেমন আছেন?',
            'আপনার সাথে একটু কথা ছিল।',
            'এলাকার বাসা বা পরিবেশ সম্পর্কে জানতে চাচ্ছিলাম।',
          ]
        : isHouseWantedPost
            ? (viewerIsOwnerOrAgent
                ? const [
                    'আসসালামু আলাইকুম, আমার একটি বাসা/ফ্ল্যাট খালি আছে।',
                    'আপনি কোন মাস থেকে উঠতে চাচ্ছেন?',
                    'আমার বাসার ছবি ও বিস্তারিত পাঠাচ্ছি।',
                  ]
                : const [
                    'আসসালামু আলাইকুম, আপনি কি রুমমেট বা সাবলেট খুঁজছেন?',
                    'আমাদের এলাকায় একটি ভালো বাসার খোঁজ আছে।',
                    'আপনার বাজেট ও পছন্দ একটু জানাবেন?',
                  ])
            : const [
                'আসসালামু আলাইকুম, বাসাটি কি এখনো খালি আছে?',
                'ভাড়া ও সার্ভিস চার্জ কত?',
                'কখন বাসাটি দেখতে আসতে পারি?',
              ];

    return Scaffold(
      backgroundColor: context.isDark ? AppColors.darkBackground : const Color(0xFFEFF3F2),
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0.8,
        titleSpacing: 0,
        title: InkWell(
          onTap: otherUserId.isNotEmpty ? () => context.push('/user/$otherUserId') : null,
          child: Row(
            children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: AppColors.primaryLight,
                  backgroundImage: otherAvatarImg,
                  child: otherAvatarImg == null
                      ? Text(
                          initial,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                            fontSize: 15,
                          ),
                        )
                      : null,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFF22C55E),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    otherName,
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    conversation?.isTenantToTenant == true
                        ? context.tr('সক্রিয় • প্রোফাইল দেখতে ট্যাপ করুন', 'Active • Tap to view profile')
                        : context.tr('সক্রিয় আছেন • প্রোফাইল দেখুন', 'Active now • View profile'),
                    style: const TextStyle(fontSize: 11, color: Color(0xFF16A34A), fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
        children: [
          // Clickable Property Context Strip (only shown when linked to a specific listing)
          if (conversation != null &&
              conversation.listingId.isNotEmpty &&
              conversation.listingTitle.isNotEmpty)
            Material(
              color: context.cardBg,
              child: InkWell(
                onTap: () => context.push('/property/${conversation.listingId}'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: context.borderCol)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.home_outlined,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          conversation.listingTitle.trim().replaceAllMapped(
                            RegExp(r'\b(.{3,}?)\s+\1\b', caseSensitive: false),
                            (m) => m.group(1)!,
                          ),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: context.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Messages List
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 34,
                            backgroundColor: AppColors.primaryLight,
                            backgroundImage: otherAvatarImg,
                            child: otherAvatarImg == null
                                ? Text(
                                    initial,
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 12),
                          Text(otherName, style: AppTextStyles.headingSmall),
                          const SizedBox(height: 6),
                          Text(
                            context.tr(
                              'এই বাসা, ভাড়া বা এলাকা সম্পর্কে সরাসরি কথা বলুন।',
                              'Start chatting directly about this home, rent, or neighborhood.',
                            ),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 18),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: quickPrompts
                                .map(
                                  (p) => _QuickPromptChip(
                                    text: p,
                                    onTap: () => _send(p),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = user != null && msg.senderUserId == user.id;
                      final showDate = index == 0 || !_isSameDay(messages[index - 1].sentAt, msg.sentAt);
                      final isLastOutgoing = isMe &&
                          index == messages.lastIndexWhere((m) => m.senderUserId == user.id);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (showDate)
                            Center(
                              child: Container(
                                margin: const EdgeInsets.symmetric(vertical: 10),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: context.cardBg.withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  _formatDateHeader(msg.sentAt),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: context.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          GestureDetector(
                            onLongPress: () => _showMessageActions(msg, isMe),
                            child: Row(
                              mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (!isMe) ...[
                                  CircleAvatar(
                                    radius: 13,
                                    backgroundColor: AppColors.primaryLight,
                                    child: Text(
                                      msg.senderName.isNotEmpty ? msg.senderName[0].toUpperCase() : 'U',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                                  constraints: BoxConstraints(
                                    maxWidth: MediaQuery.of(context).size.width * 0.74,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: isMe
                                        ? const LinearGradient(
                                            colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          )
                                        : null,
                                    color: isMe ? null : context.cardBg,
                                    borderRadius: BorderRadius.only(
                                      topLeft: const Radius.circular(16),
                                      topRight: const Radius.circular(16),
                                      bottomLeft: Radius.circular(isMe ? 16 : 4),
                                      bottomRight: Radius.circular(isMe ? 4 : 16),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.06),
                                        blurRadius: 5,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Quoted Reply Box (WhatsApp/Messenger Style)
                                      if (msg.replyToText != null && msg.replyToText!.isNotEmpty && !msg.isDeleted)
                                        Container(
                                          margin: const EdgeInsets.only(bottom: 6),
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: isMe
                                                ? Colors.white.withValues(alpha: 0.16)
                                                : context.subtleBg,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border(
                                              left: BorderSide(
                                                color: isMe ? Colors.white : AppColors.primary,
                                                width: 3,
                                              ),
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              if (msg.replyToSenderName != null)
                                                Text(
                                                  msg.replyToSenderName!,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: isMe ? Colors.white : AppColors.primary,
                                                  ),
                                                ),
                                              Text(
                                                msg.replyToText!,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: isMe ? Colors.white70 : AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      Text(
                                        msg.content,
                                        style: TextStyle(
                                          color: isMe
                                              ? (msg.isDeleted ? Colors.white70 : Colors.white)
                                              : (msg.isDeleted ? context.textMuted : context.textPrimary),
                                          fontStyle: msg.isDeleted ? FontStyle.italic : FontStyle.normal,
                                          fontSize: 14.5,
                                          height: 1.35,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          Text(
                                            _formatDateAndClock(msg.sentAt),
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: isMe ? Colors.white70 : AppColors.textMuted,
                                            ),
                                          ),
                                          if (isMe && !msg.isDeleted) ...[
                                            const SizedBox(width: 4),
                                            _BubbleDeliveryTick(status: msg.status),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Messenger/WhatsApp receipt caption under the latest outgoing message
                          if (isLastOutgoing && !msg.isDeleted)
                            Padding(
                              padding: const EdgeInsets.only(right: 4, bottom: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    msg.status == MessageDeliveryStatus.seen
                                        ? '${context.tr('দেখেছেন', 'Seen')}${msg.readAt != null ? ' • ${_formatClock(msg.readAt!)}' : ''}'
                                        : msg.status.labelBn,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: msg.status == MessageDeliveryStatus.seen
                                          ? const Color(0xFF0284C7)
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),

          // Reply Preview Bar above Composer
          if (_replyingTo != null)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              decoration: BoxDecoration(
                color: context.cardBg,
                border: Border(
                  top: BorderSide(color: context.borderCol),
                  left: const BorderSide(color: AppColors.primary, width: 4),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${context.tr('উত্তর দিচ্ছেন', 'Replying to')}: ${_replyingTo!.senderName}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          _replyingTo!.content,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() => _replyingTo = null),
                  ),
                ],
              ),
            ),

          // Message Composer (Messenger + WhatsApp Style)
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: context.cardBg,
                border: Border(top: BorderSide(color: context.borderCol)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: context.tr('মেসেজ লিখুন...', 'Message...'),
                        filled: true,
                        fillColor: context.subtleBg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: context.watch<AiConfigService>().isVoiceEnabled
                            ? IconButton(
                                icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 20),
                                tooltip: context.tr('মুখে বলুন', 'Voice Input'),
                                onPressed: () async {
                                  final text = await VoiceInputSheet.dictateText(
                                    context,
                                    title: context.trRead('বার্তা মুখে বলুন', 'Speak Message'),
                                    exampleHint: context.trRead('আপনার প্রশ্ন বা বার্তা বলুন', 'Speak your message'),
                                    fieldHint: 'Chat message in Bangladesh property rental app',
                                    samplePhrases: const [
                                      'আসসালামু আলাইকুম, এই বাসার পরিবেশ ও পানি-গ্যাস কেমন?',
                                      'ভাড়া কি আলোচনা সাপেক্ষ? কখন দেখতে আসতে পারি?',
                                    ],
                                  );
                                  if (text != null && text.isNotEmpty && mounted) {
                                    setState(() {
                                      _msgCtrl.text = _msgCtrl.text.trim().isEmpty
                                          ? text
                                          : '${_msgCtrl.text.trim()} $text';
                                    });
                                  }
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: _hasText ? AppColors.primary : Colors.grey.shade300,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _hasText ? () => _send() : null,
                      child: Padding(
                        padding: const EdgeInsets.all(11),
                        child: Icon(
                          Icons.send_rounded,
                          color: _hasText ? Colors.white : Colors.grey.shade600,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
        ),
      ),
    );
  }
}

class _BubbleDeliveryTick extends StatelessWidget {
  final MessageDeliveryStatus status;
  const _BubbleDeliveryTick({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MessageDeliveryStatus.sending:
        return const Icon(Icons.access_time_rounded, size: 13, color: Colors.white70);
      case MessageDeliveryStatus.sent:
        return const Icon(Icons.done_rounded, size: 14, color: Colors.white70);
      case MessageDeliveryStatus.delivered:
        return const Icon(Icons.done_all_rounded, size: 14, color: Colors.white70);
      case MessageDeliveryStatus.seen:
        return const Icon(Icons.done_all_rounded, size: 14, color: Color(0xFF38BDF8));
    }
  }
}

class _QuickPromptChip extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _QuickPromptChip({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      backgroundColor: context.cardBg,
      side: BorderSide(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.35)),
      label: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      onPressed: onTap,
    );
  }
}
