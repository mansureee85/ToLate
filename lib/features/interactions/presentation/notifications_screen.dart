import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../data/models/tenancy_connection_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/community_members_repository.dart';
import '../../../data/repositories/property_repository.dart';
import '../../../data/repositories/tenancy_repository.dart';
import '../../../data/repositories/tenant_residence_repository.dart';
import '../../profile/presentation/nid_verification_sheet.dart';

/// Notifications center showing Facebook-friend-request-style
/// tenancy verification requests (Accept / Decline) and active/former tenancies.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthRepository>();
    final tenancyRepo = context.watch<TenancyRepository>();
    final propertyRepo = context.watch<PropertyRepository>();
    final membersRepo = context.watch<CommunityMembersRepository>();
    PushNotificationService? pushService;
    try {
      pushService = context.watch<PushNotificationService>();
    } catch (_) {}
    final user = auth.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('বিজ্ঞপ্তি (Notifications)')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.notifications_none_rounded, size: 60, color: AppColors.textMuted),
                const SizedBox(height: 12),
                Text('বিজ্ঞপ্তি দেখতে লগইন করুন', style: AppTextStyles.headingSmall),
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

    final pendingOwnerRequests = tenancyRepo.getPendingRequestsForOwner(user.id);
    final availabilityReminders =
        propertyRepo.getListingsNeedingAvailabilityCheck(user.id);
    final pushAlerts = pushService?.alerts ?? const <AppPushAlert>[];
    final allUserConnections = tenancyRepo.getConnectionsForUser(user.id);
    final otherConnections = allUserConnections
        .where(
          (c) =>
              !(c.ownerUserId == user.id &&
                  c.status == TenancyConnectionStatus.pending),
        )
        .toList();

    final needsVerification = !user.isPhoneVerified || !user.isNidVerified;
    final newMemberEvents = membersRepo.joinEvents
        .where((e) => e.userId != user.id)
        .take(15)
        .toList();

    if (newMemberEvents.isNotEmpty || (pushService?.unreadCount ?? 0) > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (newMemberEvents.isNotEmpty) membersRepo.markJoinEventsRead();
        if ((pushService?.unreadCount ?? 0) > 0) pushService?.markAllRead();
      });
    }

    if (!needsVerification &&
        newMemberEvents.isEmpty &&
        pendingOwnerRequests.isEmpty &&
        availabilityReminders.isEmpty &&
        pushAlerts.isEmpty &&
        otherConnections.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('বিজ্ঞপ্তি', 'Notifications'))),
        body: AppEmptyState(
          icon: Icons.notifications_none_rounded,
          title: context.tr('কোনো নতুন বিজ্ঞপ্তি নেই', 'No new notifications'),
          message: context.tr(
            'ভাড়াটিয়া যাচাই অনুরোধ, অনুমোদন এবং বিজ্ঞাপন সংক্রান্ত আপডেট এখানে পাবেন।',
            'Tenant verification requests, approvals, and listing updates appear here.',
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('বিজ্ঞপ্তি', 'Notifications'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Actionable Phone OTP & NID Verification Notification Card
          if (needsVerification) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 14),
              color: const Color(0xFFF0FDF4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primaryLight,
                          child: Icon(Icons.verified_user_rounded, color: AppColors.primary, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('অ্যাকাউন্ট ভেরিফিকেশন সম্পন্ন করুন', 'Complete Account Verification'),
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                              Text(
                                context.tr(
                                  'বিশ্বস্ত প্রোফাইল ও ব্লু ভেরিফায়েড ব্যাজের জন্য নিচের ধাপগুলো সম্পন্ন করুন।',
                                  'Verify your phone and NID to earn your trusted verified badge.',
                                ),
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (!user.isPhoneVerified)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            icon: const Icon(Icons.sms_outlined, size: 16),
                            label: Text(context.tr('ফোন OTP ভেরিফাই', 'Verify Phone OTP'), style: const TextStyle(fontSize: 12.5)),
                            onPressed: () => context.push(RouteNames.verifyPhone),
                          ),
                        if (!user.isNidVerified)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.verifiedBadge,
                              side: const BorderSide(color: AppColors.verifiedBadge),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            icon: const Icon(Icons.badge_outlined, size: 16),
                            label: Text(context.tr('NID ভেরিফিকেশন', 'Verify NID'), style: const TextStyle(fontSize: 12.5)),
                            onPressed: () => NidVerificationSheet.show(context),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],

          // 7-Day "খালি আছে?" Owner Availability Reminders
          if (availabilityReminders.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.event_repeat_rounded, color: AppColors.accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr(
                      '৭-দিনের "খালি আছে?" রিমাইন্ডার (${availabilityReminders.length})',
                      '7-Day "Still Available?" Check (${availabilityReminders.length})',
                    ),
                    style: AppTextStyles.headingSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...availabilityReminders.map((listing) {
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                color: AppColors.accentLight.withValues(alpha: 0.45),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.title,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr(
                          'আপনার এই বাসাটি কি এখনো খালি আছে? নিশ্চিত করুন যাতে ভাড়াটিয়ারা সঠিক তথ্য পায়।',
                          'Is this property still available? Confirm so seekers always see fresh listings.',
                        ),
                        style: AppTextStyles.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.check_circle_outline, size: 16),
                              label: Text(context.tr('হ্যাঁ, খালি আছে', 'Still Available')),
                              onPressed: () async {
                                await propertyRepo.confirmStillAvailable(listing.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(context.trRead(
                                        'ধন্যবাদ! বিজ্ঞাপনটি সক্রিয় হিসেবে আপডেট হয়েছে।',
                                        'Thanks! Listing freshness updated.',
                                      )),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => propertyRepo.toggleOccupiedOrSold(listing.id),
                              child: Text(context.tr('ভাড়া হয়ে গেছে', 'Mark Rented')),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
          ],
          if (pendingOwnerRequests.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.person_add_alt_1_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  context.tr(
                    'ভাড়াটিয়া যাচাই অনুরোধ (${pendingOwnerRequests.length})',
                    'Tenant Verification Requests (${pendingOwnerRequests.length})',
                  ),
                  style: AppTextStyles.headingSmall,
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...pendingOwnerRequests.map(
              (req) => _PendingTenantRequestCard(connection: req),
            ),
            const SizedBox(height: 16),
          ],
          if (pushAlerts.isNotEmpty) ...[
            Text(context.tr('সাম্প্রতিক অ্যালার্ট', 'Recent Alerts'), style: AppTextStyles.headingSmall),
            const SizedBox(height: 10),
            ...pushAlerts.map((alert) {
              final isEn = context.isEnglish;
              final route = (alert.targetRoute != null && alert.targetRoute!.isNotEmpty)
                  ? alert.targetRoute!
                  : (alert.category == 'chat' ? RouteNames.inbox : null);
              final IconData iconData = alert.category == 'chat'
                  ? Icons.chat_bubble_outline_rounded
                  : alert.category == 'like'
                      ? Icons.thumb_up_alt_rounded
                      : alert.category == 'comment'
                          ? Icons.comment_outlined
                          : Icons.notifications_active_outlined;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: context.primaryTint,
                    child: Icon(iconData, color: Theme.of(context).colorScheme.primary, size: 18),
                  ),
                  title: Text(
                    isEn ? alert.titleEn : alert.titleBn,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  subtitle: Text(isEn ? alert.bodyEn : alert.bodyBn, style: AppTextStyles.bodySmall),
                  trailing: route != null ? const Icon(Icons.chevron_right_rounded, size: 18) : null,
                  onTap: route != null ? () => context.push(route) : null,
                ),
              );
            }),
            const SizedBox(height: 14),
          ],
          if (newMemberEvents.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.group_add_outlined, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  context.tr(
                    'নতুন সদস্য যুক্ত হয়েছেন (${newMemberEvents.length})',
                    'New Members Joined (${newMemberEvents.length})',
                  ),
                  style: AppTextStyles.headingSmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...newMemberEvents.map((ev) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primaryLight,
                      backgroundImage: ev.photoUrl != null ? NetworkImage(ev.photoUrl!) : null,
                      child: ev.photoUrl == null
                          ? Text(
                              ev.displayName.isNotEmpty ? ev.displayName[0].toUpperCase() : 'U',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                            )
                          : null,
                    ),
                    title: Text(
                      '${ev.displayName} (${ev.roleLabelBn})',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      context.tr('নতুন সদস্য হিসেবে ToLate-এ যোগ দিয়েছেন • প্রোফাইল দেখতে ট্যাপ করুন', 'Joined ToLate • Tap to view profile'),
                      style: AppTextStyles.bodySmall,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                    onTap: () => context.push('/user/${ev.userId}'),
                  ),
                )),
            const SizedBox(height: 14),
          ],
          if (otherConnections.isNotEmpty) ...[
            Text(context.tr('ভাড়াটিয়া সংযোগসমূহ', 'Tenancy Connections'), style: AppTextStyles.headingSmall),
            const SizedBox(height: 10),
            ...otherConnections.map(
              (conn) => _ConnectionStatusCard(
                connection: conn,
                currentUserId: user.id,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PendingTenantRequestCard extends StatelessWidget {
  final TenancyConnectionModel connection;

  const _PendingTenantRequestCard({required this.connection});

  @override
  Widget build(BuildContext context) {
    final tenancyRepo = context.read<TenancyRepository>();
    final initial = connection.tenantName.isNotEmpty
        ? connection.tenantName[0].toUpperCase()
        : 'ভ';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primaryLight,
                  backgroundImage: connection.tenantPhotoUrl != null
                      ? NetworkImage(connection.tenantPhotoUrl!)
                      : null,
                  child: connection.tenantPhotoUrl == null
                      ? Text(
                          initial,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            fontSize: 16,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        connection.tenantName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'আপনার "${connection.listingTitle}" বাসার ভাড়াটিয়া হিসেবে যুক্ত হতে চান।',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('গ্রহণ করুন'),
                    onPressed: () async {
                      final residenceRepo = context.read<TenantResidenceRepository>();
                      await tenancyRepo.acceptTenancyRequest(connection.id);
                      await residenceRepo.markVerifiedByOwner(
                        tenantUserId: connection.tenantUserId,
                        ownerUserId: connection.ownerUserId,
                        listingId: connection.listingId,
                        buildingId: connection.buildingId,
                        connectionId: connection.id,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${connection.tenantName} এখন আপনার যাচাইকৃত ভাড়াটিয়া হিসেবে যুক্ত হয়েছেন।',
                            ),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('বাতিল'),
                    onPressed: () async {
                      await tenancyRepo.declineTenancyRequest(connection.id);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectionStatusCard extends StatelessWidget {
  final TenancyConnectionModel connection;
  final String currentUserId;

  const _ConnectionStatusCard({
    required this.connection,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final isOwner = connection.ownerUserId == currentUserId;
    final statusColor = switch (connection.status) {
      TenancyConnectionStatus.activeTenant => AppColors.primary,
      TenancyConnectionStatus.formerTenant => Colors.teal,
      TenancyConnectionStatus.pending => Colors.amber.shade900,
      TenancyConnectionStatus.declined => AppColors.error,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => context.push('/property/${connection.listingId}'),
        leading: CircleAvatar(
          backgroundColor: AppColors.primaryLight,
          child: Icon(
            connection.canWriteReview ? Icons.verified_rounded : Icons.home_outlined,
            color: statusColor,
          ),
        ),
        title: Text(
          isOwner ? connection.tenantName : connection.listingTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isOwner
                  ? 'বাসা: ${connection.listingTitle}'
                  : 'মালিক: ${connection.ownerName}',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              connection.status.labelBn,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: statusColor,
              ),
            ),
          ],
        ),
        trailing: connection.status == TenancyConnectionStatus.activeTenant
            ? TextButton(
                onPressed: () async {
                  await context.read<TenancyRepository>().markTenantMovedOut(connection.id);
                },
                child: const Text('বাসা ছেড়েছে', style: TextStyle(fontSize: 11.5)),
              )
            : const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
