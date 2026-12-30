import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../data/models/interaction_models.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/community_members_repository.dart';
import '../../../data/repositories/interaction_repository.dart';
import '../../../data/repositories/property_repository.dart';

/// Messenger + WhatsApp style Messaging Inbox with search, delivery ticks, unread badges & New Chat directory.
class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<AuthRepository>().currentUser?.id;
      context.read<CommunityMembersRepository>().startListening(uid);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'এইমাত্র';
    if (now.year == dt.year && now.month == dt.month && now.day == dt.day) {
      final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final m = dt.minute.toString().padLeft(2, '0');
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return '$h:$m $ampm';
    }
    if (diff.inDays == 1) return 'গতকাল';
    return '${dt.day}/${dt.month}';
  }

  Future<void> _openNewChatSheet(BuildContext context) async {
    final auth = context.read<AuthRepository>();
    final user = auth.currentUser;
    if (user == null) return;
    final repo = context.read<InteractionRepository>();
    final listings = context.read<PropertyRepository>().searchListings(const PropertySearchFilter());

    // Collect real owners from published listings + registered Firestore users
    final directoryMap = <String, ChatDirectoryUser>{};
    for (final l in listings) {
      if (l.ownerUserId == user.id || l.ownerUserId.isEmpty) continue;
      final displayName = (l.ownerDisplayName ?? '').trim();
      directoryMap[l.ownerUserId] = ChatDirectoryUser(
        id: l.ownerUserId,
        name: displayName.isNotEmpty ? displayName : 'বাড়ির মালিক',
        roleLabel: 'বিজ্ঞাপনদাতা',
        subtitle: l.title,
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => FutureBuilder<List<ChatDirectoryUser>>(
        future: repo.fetchRegisteredUsersForChat(user.id),
        builder: (ctx, snap) {
          final merged = <String, ChatDirectoryUser>{...directoryMap};
          for (final u in (snap.data ?? const <ChatDirectoryUser>[])) {
            merged.putIfAbsent(u.id, () => u);
          }
          final users = merged.values.toList();

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.65,
            maxChildSize: 0.9,
            minChildSize: 0.4,
            builder: (_, scrollCtrl) => Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
                    children: [
                      const Icon(Icons.edit_square, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        context.tr('নতুন চ্যাট শুরু করুন', 'Start New Chat'),
                        style: AppTextStyles.headingSmall,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: snap.connectionState == ConnectionState.waiting && users.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : users.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  context.tr(
                                    'এই মুহূর্তে চ্যাট করার মতো অন্য কোনো রেজিস্টার্ড ইউজার পাওয়া যায়নি। যেকোনো বিজ্ঞাপন বা রিভিউ থেকে সরাসরি "বার্তা দিন" চেপে চ্যাট শুরু করতে পারবেন।',
                                    'No other registered users found yet. You can start a chat from any listing or review.',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                                ),
                              ),
                            )
                          : ListView.separated(
                              controller: scrollCtrl,
                              itemCount: users.length,
                              separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                              itemBuilder: (_, idx) {
                                final target = users[idx];
                                final members = ctx.watch<CommunityMembersRepository>().members;
                                String? photoUrl;
                                for (final m in members) {
                                  if (m.id == target.id) {
                                    photoUrl = m.profilePhotoUrl;
                                    break;
                                  }
                                }
                                final avatarImg = AppImageHelper.provider(photoUrl);
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppColors.primaryLight,
                                    backgroundImage: avatarImg,
                                    child: avatarImg == null
                                        ? Text(
                                            (target.name.trim().isNotEmpty ? target.name.trim()[0] : 'U')
                                                .toUpperCase(),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                            ),
                                          )
                                        : null,
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          target.name,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (target.roleLabel != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryLight,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            target.roleLabel!,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  subtitle: target.subtitle != null
                                      ? Text(
                                          target.subtitle!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.bodySmall,
                                        )
                                      : null,
                                  trailing: const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.primary, size: 20),
                                  onTap: () async {
                                    Navigator.pop(ctx);
                                    final conv = await repo.startOrGetDirectConversation(
                                      currentUserId: user.id,
                                      currentUserName: user.displayName ?? 'ব্যবহারকারী',
                                      otherUserId: target.id,
                                      otherUserName: target.name,
                                      listingId: '',
                                      listingTitle: '',
                                      isTenantToTenant: target.roleLabel == 'ভাড়াটিয়া',
                                    );
                                    if (context.mounted) {
                                      context.push('/chat/${conv.id}');
                                    }
                                  },
                                );
                              },
                            ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthRepository>();
    final user = auth.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('চ্যাট', 'Chats'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.chat_bubble_outline_rounded, size: 60, color: AppColors.textMuted),
                const SizedBox(height: 12),
                Text(context.tr('মেসেজ দেখতে লগইন করুন', 'Sign in to view messages'), style: AppTextStyles.headingSmall),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => context.push(RouteNames.loginPhone),
                  child: Text(context.tr('লগইন করুন', 'Sign In')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final repo = context.watch<InteractionRepository>();
    final allConversations = repo.getConversationsForUser(user.id);
    final conversations = _query.trim().isEmpty
        ? allConversations
        : allConversations.where((c) {
            final q = _query.toLowerCase();
            return c.otherParticipantName(user.id).toLowerCase().contains(q) ||
                c.listingTitle.toLowerCase().contains(q) ||
                c.lastMessageText.toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: Text(
          context.tr('মেসেজ', 'Messages'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (allConversations.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.add_comment_outlined, color: AppColors.primary),
              tooltip: context.tr('মেসেজ পাঠান', 'New Message'),
              onPressed: () => _openNewChatSheet(context),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
        children: [
          // Messenger-style Search Bar (always visible)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: context.tr('নাম বা বাসা খুঁজুন...', 'Search chats...'),
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textMuted),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: context.subtleBg,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: conversations.isEmpty
                ? AppEmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: context.tr('এখনো কোনো কথোপকথন নেই', 'No conversations yet'),
                    message: context.tr(
                      'যেকোনো বাসার মালিক বা ভাড়াটিয়ার সাথে সরাসরি কথা বলতে নিচের বাটনে ট্যাপ করুন।',
                      'Tap below to message a property owner or tenant directly.',
                    ),
                    actionLabel: context.tr('চ্যাট শুরু করুন', 'Start Chat'),
                    onAction: () => _openNewChatSheet(context),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 84),
                    itemCount: conversations.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 76),
                    itemBuilder: (context, index) {
                      final conv = conversations[index];
                      final otherName = conv.otherParticipantName(user.id);
                      final otherUid = conv.participantUserIds
                          .firstWhere((id) => id != user.id, orElse: () => '');
                      final members = context.watch<CommunityMembersRepository>().members;
                      String? otherPhotoUrl;
                      for (final m in members) {
                        if (m.id == otherUid) {
                          otherPhotoUrl = m.profilePhotoUrl;
                          break;
                        }
                      }
                      final avatarImg = AppImageHelper.provider(otherPhotoUrl);
                      final initial = otherName.isNotEmpty ? otherName[0].toUpperCase() : 'ভ';
                      final unread = repo.getUnreadCountForConversation(conv.id, user.id);
                      final lastMsg = repo.getLastMessageForConversation(conv.id);
                      final sentByMe = lastMsg != null && lastMsg.senderUserId == user.id;

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        onTap: () => context.push('/chat/${conv.id}'),
                        leading: Stack(
                          children: [
                            CircleAvatar(
                              radius: 25,
                              backgroundColor: AppColors.primaryLight,
                              backgroundImage: avatarImg,
                              child: avatarImg == null
                                  ? Text(
                                      initial,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 17,
                                        color: AppColors.primary,
                                      ),
                                    )
                                  : null,
                            ),
                            Positioned(
                              right: 1,
                              bottom: 1,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF22C55E),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                          ],
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                otherName,
                                style: TextStyle(
                                  fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w700,
                                  fontSize: 15,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              _formatTime(conv.lastMessageTime),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.normal,
                                color: unread > 0 ? AppColors.primary : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Row(
                              children: [
                                if (sentByMe) ...[
                                  _InboxStatusTick(status: lastMsg.status),
                                  const SizedBox(width: 4),
                                ],
                                Expanded(
                                  child: Text(
                                    conv.lastMessageText,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.normal,
                                      color: unread > 0 ? context.textPrimary : context.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (unread > 0)
                                  Container(
                                    margin: const EdgeInsets.only(left: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '$unread',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                      );
                    },
                  ),
          ),
        ],
      ),
        ),
      ),
    );
  }
}

class _InboxStatusTick extends StatelessWidget {
  final MessageDeliveryStatus status;
  const _InboxStatusTick({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MessageDeliveryStatus.sending:
        return const Icon(Icons.access_time_rounded, size: 14, color: AppColors.textMuted);
      case MessageDeliveryStatus.sent:
        return const Icon(Icons.done_rounded, size: 15, color: AppColors.textMuted);
      case MessageDeliveryStatus.delivered:
        return const Icon(Icons.done_all_rounded, size: 15, color: AppColors.textMuted);
      case MessageDeliveryStatus.seen:
        return const Icon(Icons.done_all_rounded, size: 15, color: Color(0xFF0EA5E9));
    }
  }
}
