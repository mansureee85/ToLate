import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../app/app_text_styles.dart';
import '../../../../app/route_names.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/media/app_image_helper.dart';
import '../../../../core/services/ai_config_service.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/widgets/voice_input_sheet.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/social_post_repository.dart';

/// Facebook-style Public Comments Bottom Sheet with live `@mention` autocomplete & voice input.
class PostCommentsSheet extends StatefulWidget {
  final String targetId;
  final String title;
  final String? ownerName;
  final String? ownerUserId;

  const PostCommentsSheet({
    super.key,
    required this.targetId,
    required this.title,
    this.ownerName,
    this.ownerUserId,
  });

  static Future<void> show(
    BuildContext context, {
    required String targetId,
    required String title,
    String? ownerName,
    String? ownerUserId,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PostCommentsSheet(
        targetId: targetId,
        title: title,
        ownerName: ownerName,
        ownerUserId: ownerUserId,
      ),
    );
  }

  @override
  State<PostCommentsSheet> createState() => _PostCommentsSheetState();
}

class _PostCommentsSheetState extends State<PostCommentsSheet> {
  final TextEditingController _commentCtrl = TextEditingController();
  String? _activeMentionQuery;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  void _onTextChanged(String val) {
    final match = RegExp(r'@([\w\u0980-\u09FF._-]*)$').firstMatch(val);
    setState(() {
      _activeMentionQuery = match?.group(1);
    });
  }

  void _insertMention(String displayName) {
    final handle = displayName.trim().replaceAll(' ', '_');
    final current = _commentCtrl.text;
    final updated = current.replaceFirst(
      RegExp(r'@[\w\u0980-\u09FF._-]*$'),
      '@$handle ',
    );
    _commentCtrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
    setState(() => _activeMentionQuery = null);
  }

  Future<void> _submitComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;

    final auth = context.read<AuthRepository>();
    if (!auth.isAuthenticated || auth.currentUser == null) {
      Navigator.pop(context);
      context.push(RouteNames.loginPhone);
      return;
    }

    final user = auth.currentUser!;
    final socialRepo = context.read<SocialPostRepository>();
    final comment = await socialRepo.addComment(
      targetId: widget.targetId,
      authorUserId: user.id,
      authorName: user.displayName ?? context.trRead('ব্যবহারকারী', 'User'),
      authorPhotoUrl: user.profilePhotoUrl,
      text: text,
      ownerUserId: widget.ownerUserId,
      postTitle: widget.title,
    );

    // Trigger notification if someone was @mentioned
    if (comment.mentionedNames.isNotEmpty && mounted) {
      try {
        await context.read<PushNotificationService>().pushAlert(
              titleBn: '${comment.authorName} আপনাকে মেনশন করেছেন',
              titleEn: '${comment.authorName} mentioned you',
              bodyBn: '"${widget.title}" পোস্টে: ${comment.text}',
              bodyEn: 'On "${widget.title}": ${comment.text}',
              category: 'mention',
            );
      } catch (_) {}
    }

    _commentCtrl.clear();
    setState(() => _activeMentionQuery = null);
  }

  @override
  Widget build(BuildContext context) {
    final socialRepo = context.watch<SocialPostRepository>();
    final comments = socialRepo.getComments(widget.targetId);
    final mentionSuggestions = _activeMentionQuery != null
        ? socialRepo.getMentionSuggestions(
            _activeMentionQuery!,
            extraNames: [
              if (widget.ownerName != null && widget.ownerName!.trim().isNotEmpty)
                widget.ownerName!.trim(),
            ],
          )
        : const <String>[];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 4),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.comment_outlined, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.tr('কমেন্টসমূহ (${comments.length})', 'Comments (${comments.length})'),
                          style: AppTextStyles.headingSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: comments.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.forum_outlined, size: 40, color: AppColors.textMuted),
                                const SizedBox(height: 8),
                                Text(
                                  context.tr(
                                    'এখনো কোনো কমেন্ট নেই। প্রথম কমেন্ট করুন বা @ লিখে পরিচিত কাউকে মেনশন করুন!',
                                    'No comments yet. Write the first comment or type @ to mention someone!',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.all(14),
                          itemCount: comments.length,
                          itemBuilder: (context, idx) {
                            final c = comments[idx];
                            final avatar = AppImageHelper.provider(c.authorPhotoUrl);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 17,
                                    backgroundColor: AppColors.primaryLight,
                                    backgroundImage: avatar,
                                    child: avatar == null
                                        ? Text(
                                            c.authorName.isNotEmpty ? c.authorName[0].toUpperCase() : 'U',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                              fontSize: 13,
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: context.subtleBg,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  c.authorName,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              Text(
                                                '${c.createdAt.day}/${c.createdAt.month}',
                                                style: AppTextStyles.bodySmall.copyWith(fontSize: 10.5),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          _MentionHighlightedText(text: c.text),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),

                // Live @mention suggestions strip
                if (mentionSuggestions.isNotEmpty)
                  Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: context.subtleBg,
                      border: Border(top: BorderSide(color: context.borderCol)),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: mentionSuggestions.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (context, idx) {
                        final name = mentionSuggestions[idx];
                        return ActionChip(
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(Icons.alternate_email_rounded, size: 14, color: AppColors.primary),
                          label: Text(name, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                          onPressed: () => _insertMention(name),
                        );
                      },
                    ),
                  ),

                // Comment composer
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                    decoration: BoxDecoration(
                      color: context.cardBg,
                      border: Border(top: BorderSide(color: context.borderCol)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commentCtrl,
                            onChanged: _onTextChanged,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _submitComment(),
                            decoration: InputDecoration(
                              hintText: context.tr(
                                'কমেন্ট লিখুন (@ দিয়ে মেনশন করুন)...',
                                'Write a comment (type @ to mention)...',
                              ),
                              filled: true,
                              fillColor: context.subtleBg,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              suffixIcon: context.watch<AiConfigService>().isVoiceEnabled
                                  ? IconButton(
                                      icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 19),
                                      onPressed: () async {
                                        final spoken = await VoiceInputSheet.dictateText(
                                          context,
                                          title: context.trRead('কমেন্ট মুখে বলুন', 'Speak Comment'),
                                          exampleHint: context.trRead('আপনার মতামত বা প্রশ্ন বলুন', 'Speak your comment'),
                                          fieldHint: 'Public comment on a property post',
                                          samplePhrases: const [
                                            'ফ্ল্যাটটি কি এখনো খালি আছে?',
                                            'গ্যাস ও সার্ভিস চার্জ কত পড়বে?',
                                            'বাসাটি সরাসরি দেখতে কবে আসা যাবে?',
                                          ],
                                        );
                                        if (spoken != null && spoken.isNotEmpty && mounted) {
                                          setState(() {
                                            _commentCtrl.text = _commentCtrl.text.trim().isEmpty
                                                ? spoken
                                                : '${_commentCtrl.text.trim()} $spoken';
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
                            onPressed: _submitComment,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Renders comment text with `@mentions` highlighted in bold emerald.
class _MentionHighlightedText extends StatelessWidget {
  final String text;

  const _MentionHighlightedText({required this.text});

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'@[\w\u0980-\u09FF._-]+');
    var lastEnd = 0;
    for (final match in regex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(0),
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
      lastEnd = match.end;
    }
    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }
    return RichText(
      text: TextSpan(
        style: AppTextStyles.bodyMedium.copyWith(fontSize: 13.5, height: 1.35),
        children: spans,
      ),
    );
  }
}
