import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../data/repositories/community_members_repository.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final communityRepo = context.watch<CommunityMembersRepository>();
    final allMembers = communityRepo.members;
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? allMembers
        : allMembers.where((u) {
            final name = (u.displayName ?? '').toLowerCase();
            final phone = (u.phoneNumber ?? '').toLowerCase();
            final email = (u.email ?? '').toLowerCase();
            return name.contains(q) || phone.contains(q) || email.contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('ব্যবহারকারী তালিকা (${allMembers.length})'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: 'নাম, ফোন বা ইমেইল দিয়ে খুঁজুন...',
                filled: true,
                fillColor: AppColors.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const AppEmptyState(
                    icon: Icons.people_outline_rounded,
                    title: 'কোনো ব্যবহারকারী পাওয়া যায়নি',
                    message: 'নতুন ব্যবহারকারীরা সাইন-আপ করলে তাদের তালিকা এখানে দেখা যাবে।',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final u = filtered[index];
                      final name = (u.displayName?.trim().isNotEmpty == true)
                          ? u.displayName!.trim()
                          : (u.email ?? u.phoneNumber ?? 'সদস্য');
                      final initial = name.isNotEmpty ? name[0].toUpperCase() : 'স';
                      final rolesText = u.roles.map((r) => r.name).join(', ');

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          onTap: () => context.push('/user/${u.id}'),
                          leading: CircleAvatar(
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
                                  name,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (u.isNidVerified)
                                const Padding(
                                  padding: EdgeInsets.only(left: 4),
                                  child: Icon(Icons.verified_rounded,
                                      size: 16, color: AppColors.verifiedBadge),
                                ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (u.phoneNumber != null && u.phoneNumber!.isNotEmpty)
                                Text('📞 ${u.phoneNumber}', style: AppTextStyles.bodySmall),
                              if (u.email != null && u.email!.isNotEmpty)
                                Text('✉️ ${u.email}', style: AppTextStyles.bodySmall),
                              if (rolesText.isNotEmpty)
                                Text('ভূমিকা: $rolesText', style: AppTextStyles.bodySmall),
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
