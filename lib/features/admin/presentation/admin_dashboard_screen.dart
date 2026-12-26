import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/services/firebase_service.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../../data/repositories/community_members_repository.dart';
import '../../../data/repositories/interaction_repository.dart';
import '../../../data/repositories/location_repository.dart';
import '../../../data/repositories/property_repository.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  void _showDatabaseStatusDialog(
    BuildContext context, {
    required int totalUsers,
    required int totalListings,
  }) {
    final syncErr = context.read<CommunityMembersRepository>().lastSyncError;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.cloud_done_rounded, color: AppColors.success),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'ডাটাবেজ কানেকশন স্ট্যাটাস',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• Firebase Firestore: ${FirebaseService.isConfigured ? "সংযুক্ত (Active)" : "অফলাইন"}'),
            const SizedBox(height: 6),
            Text('• Cloudinary CDN: ${CloudinaryService.isConfigured ? "সক্রিয় (uazgjtfx)" : "কনফিগার করা নেই"}'),
            const SizedBox(height: 6),
            Text('• মোট নিবন্ধিত ইউজার: $totalUsers জন'),
            const SizedBox(height: 4),
            Text('• মোট প্রকাশিত বিজ্ঞাপন: $totalListings টি'),
            if (syncErr != null && syncErr.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'সিঙ্ক বার্তা: $syncErr',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.error),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('বন্ধ করুন'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('এখনই সিঙ্ক করুন'),
            onPressed: () async {
              Navigator.pop(ctx);
              await Future.wait([
                context.read<CommunityMembersRepository>().refreshMembersNow(),
                context.read<PropertyRepository>().fetchListingsFromCloud(),
              ]);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('ডাটাবেজ সফলভাবে সিঙ্ক হয়েছে!'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  void _showZeroDummyPolicyDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: AppColors.primary),
            SizedBox(width: 8),
            Expanded(child: Text('ভুয়া ডাটা প্রতিরোধ নীতি')),
          ],
        ),
        content: const Text(
          'ToLate অ্যাপে কোনো ডামি বা নকল বিজ্ঞাপন, ইউজার বা রিভিউ নেই।\n\n'
          '• প্রতিটি নতুন ইউজারকে রিয়েল Gmail ভেরিফিকেশন বা SMS OTP সম্পন্ন করতে হয়।\n'
          '• অ্যাডমিন ভেরিফিকেশন সেন্টার ও রিপোর্ট কিউ থেকে যেকোনো সন্দেহজনক অ্যাকাউন্ট বা বিজ্ঞাপন স্থগিত করা যায়।',
          style: TextStyle(fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go(RouteNames.adminVerification);
            },
            child: const Text('ভেরিফিকেশন সেন্টার'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go(RouteNames.adminReports);
            },
            child: const Text('রিপোর্ট কিউ দেখুন'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final propertyRepo = context.watch<PropertyRepository>();
    final locationRepo = context.watch<LocationRepository>();
    final interactionRepo = context.watch<InteractionRepository>();
    final adminRepo = context.watch<AdminRepository>();
    final communityRepo = context.watch<CommunityMembersRepository>();

    final totalUsers = communityRepo.members.length;
    final totalBuildings = propertyRepo.buildings.length;
    final totalUnits = propertyRepo.units.length;
    final totalPublishedListings = propertyRepo.publishedListings.length;
    final pendingReports = interactionRepo.reports.length;
    final pendingProposedAreas = locationRepo.proposedAreas.length;
    final totalAuditLogs = adminRepo.auditLogs.length;

    final cards = [
      _MetricItem('নিবন্ধিত ব্যবহারকারী', '$totalUsers', Icons.people_alt_rounded, Colors.deepPurple, RouteNames.adminUsers),
      _MetricItem('প্রকাশিত বিজ্ঞাপন', '$totalPublishedListings', Icons.apartment_rounded, AppColors.primary, RouteNames.adminListings),
      _MetricItem('নিবন্ধিত ভবন', '$totalBuildings', Icons.domain_rounded, Colors.teal, RouteNames.adminListings),
      _MetricItem('মোট ফ্ল্যাট / ইউনিট', '$totalUnits', Icons.meeting_room_outlined, Colors.indigo, RouteNames.adminListings),
      _MetricItem('রিপোর্ট / অভিযোগ', '$pendingReports', Icons.flag_rounded, Colors.orange, RouteNames.adminReports),
      _MetricItem('প্রস্তাবিত এরিয়া', '$pendingProposedAreas', Icons.add_location_alt_rounded, Colors.blue, RouteNames.adminLocations),
      _MetricItem('অডিট লগ রেকর্ড', '$totalAuditLogs', Icons.history_edu_rounded, Colors.blueGrey, RouteNames.adminAudit),
    ];

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ওভারভিউ ড্যাশবোর্ড', style: AppTextStyles.headingMedium),
            const SizedBox(height: 4),
            const Text(
              'জিরো-ডামি ডাটা পলিসি অনুসারে লাইভ পরিসংখ্যান:',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 14),

            // Uniform-height responsive Grid (2 cols on mobile, 3-4 on wide)
            LayoutBuilder(
              builder: (ctx, constraints) {
                final cols = constraints.maxWidth >= 900
                    ? 4
                    : (constraints.maxWidth >= 600 ? 3 : 2);
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cards.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.55,
                  ),
                  itemBuilder: (_, idx) => _metricCard(context, cards[idx]),
                );
              },
            ),
            const SizedBox(height: 24),

            // Interactive System & Database Status (Every row is clickable!)
            Text('সিস্টেম ও ডাটাবেজ স্ট্যাটাস', style: AppTextStyles.headingSmall),
            const SizedBox(height: 10),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _statusRow(
                    title: 'ডাটাবেজ কানেকশন',
                    status: FirebaseService.isConfigured ? 'সক্রিয় (Active)' : 'অফলাইন',
                    icon: Icons.cloud_done_rounded,
                    color: AppColors.success,
                    onTap: () => _showDatabaseStatusDialog(
                      context,
                      totalUsers: totalUsers,
                      totalListings: totalPublishedListings,
                    ),
                  ),
                  const Divider(height: 1),
                  _statusRow(
                    title: 'বাংলাদেশ প্রশাসনিক লোকেশন',
                    status: '৮ বিভাগ, ৬৪ জেলা লোডকৃত',
                    icon: Icons.check_circle_outline,
                    color: AppColors.success,
                    onTap: () => context.go(RouteNames.adminLocations),
                  ),
                  const Divider(height: 1),
                  _statusRow(
                    title: 'ভুয়া ডাটা প্রতিরোধ নীতি',
                    status: 'কঠোরভাবে বলবৎ',
                    icon: Icons.shield_outlined,
                    color: AppColors.primary,
                    onTap: () => _showZeroDummyPolicyDialog(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _metricCard(BuildContext context, _MetricItem item) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.go(item.route),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? Theme.of(context).cardColor : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? Colors.white12 : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(item.icon, color: item.color, size: 20),
              ],
            ),
            Text(
              item.count,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: item.color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusRow({
    required String title,
    required String status,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color, size: 22),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
      ),
      subtitle: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
    );
  }
}

class _MetricItem {
  final String title;
  final String count;
  final IconData icon;
  final Color color;
  final String route;

  const _MetricItem(this.title, this.count, this.icon, this.color, this.route);
}

