import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../data/models/interaction_models.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/interaction_repository.dart';

class InquiriesDashboardScreen extends StatelessWidget {
  const InquiriesDashboardScreen({super.key});

  Future<void> _openDirectChat(
    BuildContext context,
    InquiryModel inq,
  ) async {
    final auth = context.read<AuthRepository>();
    final user = auth.currentUser;
    if (user == null) return;

    final isSender = inq.senderUserId == user.id;
    final otherUserId = isSender ? inq.recipientOwnerUserId : inq.senderUserId;
    final otherUserName = isSender ? 'বাড়ির মালিক' : inq.senderName;

    if (otherUserId == user.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('এটি আপনার নিজের পাঠানো অনুসন্ধান বার্তা।')),
      );
      return;
    }

    try {
      final conv = await context.read<InteractionRepository>().startOrGetDirectConversation(
            currentUserId: user.id,
            currentUserName: user.displayName ?? 'ব্যবহারকারী',
            otherUserId: otherUserId,
            otherUserName: otherUserName,
            listingId: inq.listingId,
            listingTitle: inq.listingTitle,
            isTenantToTenant: false,
          );
      if (context.mounted) {
        context.push('/chat/${conv.id}');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthRepository>();
    final interactionRepo = context.watch<InteractionRepository>();
    final userId = auth.currentUser?.id ?? '';
    final inquiries = interactionRepo.getInquiriesForUser(userId);

    return Scaffold(
      appBar: AppBar(title: const Text('অনুসন্ধান ও বার্তা (Inquiries)')),
      body: inquiries.isEmpty
          ? const AppEmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'কোনো অনুসন্ধান বার্তা নেই',
              message: 'আপনার প্রপার্টিতে কোনো আগ্রহী ভাড়াটিয়া বা ক্রেতা প্রশ্ন পাঠালে এখানে দেখতে পাবেন।',
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: inquiries.length,
              itemBuilder: (context, index) {
                final inq = inquiries[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    onTap: () => _openDirectChat(context, inq),
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.primaryLight,
                      child: Icon(Icons.person, color: AppColors.primary),
                    ),
                    title: Text(inq.listingTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text('${inq.senderName}: "${inq.messageText}"'),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'তারিখ: ${inq.createdAt.day}/${inq.createdAt.month}/${inq.createdAt.year}',
                                style: AppTextStyles.bodySmall,
                              ),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(Icons.chat_rounded, size: 16),
                              label: const Text('চ্যাট খুলুন', style: TextStyle(fontSize: 12)),
                              onPressed: () => _openDirectChat(context, inq),
                            ),
                          ],
                        ),
                      ],
                    ),
                    trailing: inq.isAnswered
                        ? const Icon(Icons.check_circle, color: AppColors.success, size: 20)
                        : const Icon(Icons.mark_chat_unread_outlined, color: AppColors.accent, size: 20),
                  ),
                );
              },
            ),
    );
  }
}

