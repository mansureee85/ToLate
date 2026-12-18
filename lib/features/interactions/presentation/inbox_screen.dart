import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/interaction_repository.dart';

/// Messaging Inbox listing Tenant ↔ Tenant and Tenant ↔ Owner conversations.
class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'এইমাত্র';
    if (diff.inHours < 1) return '${diff.inMinutes} মি.';
    if (diff.inDays < 1) return '${diff.inHours} ঘ.';
    return '${dt.day}/${dt.month}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthRepository>();
    final user = auth.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('মেসেজ ইনবক্স')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.chat_bubble_outline_rounded, size: 60, color: AppColors.textMuted),
                const SizedBox(height: 12),
                Text('মেসেজ দেখতে লগইন করুন', style: AppTextStyles.headingSmall),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.push(RouteNames.loginPhone),
                  child: const Text('লগইন করুন'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final conversations =
        context.watch<InteractionRepository>().getConversationsForUser(user.id);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('মেসেজ ইনবক্স', 'Message Inbox'))),
      body: conversations.isEmpty
          ? AppEmptyState(
              icon: Icons.forum_outlined,
              title: context.tr('কোনো মেসেজ নেই', 'No messages yet'),
              message: context.tr(
                'যেকোনো বাসার যাচাইকৃত ভাড়াটিয়ার রিভিউ থেকে "বার্তা দিন" চেপে সরাসরি তথ্য আদান-প্রদান করতে পারবেন।',
                'Tap "Message" on any verified tenant review to chat directly and exchange info.',
              ),
            )
          : ListView.separated(
              itemCount: conversations.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final conv = conversations[index];
                final otherName = conv.otherParticipantName(user.id);
                final initial =
                    otherName.isNotEmpty ? otherName[0].toUpperCase() : 'ভ';

                return ListTile(
                  onTap: () => context.push('/chat/${conv.id}'),
                  leading: CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primaryLight,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          otherName,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (conv.isTenantToTenant)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'ভাড়াটিয়া চ্যাট',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (conv.listingTitle.isNotEmpty)
                        Text(
                          conv.listingTitle,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      Text(
                        conv.lastMessageText,
                        style: AppTextStyles.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  trailing: Text(
                    _formatTime(conv.lastMessageTime),
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                  ),
                );
              },
            ),
    );
  }
}
