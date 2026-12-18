import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/interaction_repository.dart';

/// Direct 1-on-1 Chat Screen supporting Tenant ↔ Tenant information exchange.
class ChatScreen extends StatefulWidget {
  final String conversationId;

  const ChatScreen({super.key, required this.conversationId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;

    final user = context.read<AuthRepository>().currentUser;
    if (user == null) return;

    _msgCtrl.clear();
    await context.read<InteractionRepository>().sendMessage(
          conversationId: widget.conversationId,
          senderUserId: user.id,
          senderName: user.displayName ?? 'ভাড়াটিয়া',
          content: text,
        );

    if (mounted && _scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthRepository>().currentUser;
    final repo = context.watch<InteractionRepository>();
    final conversation = repo.getConversationById(widget.conversationId);
    final messages = repo.getMessagesForConversation(widget.conversationId);

    final title = conversation != null && user != null
        ? conversation.otherParticipantName(user.id)
        : context.tr('মেসেজ', 'Messages');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            if (conversation != null && conversation.isTenantToTenant)
              Text(
                context.tr('ভাড়াটিয়া ↔ ভাড়াটিয়া তথ্য আদান-প্রদান', 'Tenant ↔ Tenant Direct Chat'),
                style: const TextStyle(fontSize: 11, color: AppColors.primary),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (conversation != null && conversation.listingTitle.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: AppColors.primaryLight.withValues(alpha: 0.45),
              child: Row(
                children: [
                  const Icon(Icons.home_outlined, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      context.tr('প্রপার্টি: ${conversation.listingTitle}', 'Property: ${conversation.listingTitle}'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        context.tr(
                          'এই বাসা, এলাকা বা মালিক সম্পর্কে জানতে প্রথম বার্তাটি পাঠান।',
                          'Send your first message to ask about this home, area, or landlord.',
                        ),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(14),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = user != null && msg.senderUserId == user.id;

                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.76,
                          ),
                          decoration: BoxDecoration(
                            color: isMe ? AppColors.primary : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(14),
                              topRight: const Radius.circular(14),
                              bottomLeft: Radius.circular(isMe ? 14 : 4),
                              bottomRight: Radius.circular(isMe ? 4 : 14),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isMe)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Text(
                                    msg.senderName,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              Text(
                                msg.content,
                                style: TextStyle(
                                  color: isMe ? Colors.white : AppColors.textPrimary,
                                  fontSize: 14,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${msg.sentAt.hour.toString().padLeft(2, '0')}:${msg.sentAt.minute.toString().padLeft(2, '0')}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isMe ? Colors.white70 : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Message composer
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: context.tr('বার্তা লিখুন...', 'Write a message...'),
                        filled: true,
                        fillColor: AppColors.surfaceVariant,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: context.watch<AiConfigService>().isVoiceEnabled
                            ? IconButton(
                                icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 20),
                                tooltip: context.tr('মুখে বলুন', 'Speak'),
                                onPressed: () async {
                                  final text = await VoiceInputSheet.dictateText(
                                    context,
                                    title: context.trRead('বার্তা মুখে বলুন', 'Speak Message'),
                                    exampleHint: context.trRead('আপনার প্রশ্ন বা বার্তা বলুন', 'Speak your message'),
                                    fieldHint: 'Chat message in Bangladesh property rental app',
                                    samplePhrases: const [
                                      'আসসালামু আলাইকুম, এই বাসার পরিবেশ ও পানি-গ্যাস কেমন?',
                                      'মালিকের ব্যবহার কেমন এবং ভাড়া কি আলোচনা সাপেক্ষ?',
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
                  const SizedBox(width: 6),
                  CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                      onPressed: _send,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
