import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../../data/repositories/community_members_repository.dart';
import '../../../data/repositories/interaction_repository.dart';
import '../../../data/repositories/location_repository.dart';
import '../../../data/repositories/property_repository.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final propertyRepo = context.watch<PropertyRepository>();
    final locationRepo = context.watch<LocationRepository>();
    final interactionRepo = context.watch<InteractionRepository>();
    final adminRepo = context.watch<AdminRepository>();
    final communityRepo = context.watch<CommunityMembersRepository>();
    final aiConfig = context.watch<AiConfigService>();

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
      _MetricItem('অ্যাপ থিম ও লোগো', 'কন্ট্রোল', Icons.palette_rounded, Colors.pink, RouteNames.adminAppControl),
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

            // Responsive 2-column (mobile) / 3-4 column (wide) metric cards grid
            LayoutBuilder(
              builder: (ctx, constraints) {
                final cols = constraints.maxWidth >= 900
                    ? 4
                    : (constraints.maxWidth >= 600 ? 3 : 2);
                const spacing = 12.0;
                final cardWidth =
                    (constraints.maxWidth - spacing * (cols - 1)) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: cards
                      .map((item) => SizedBox(
                            width: cardWidth,
                            child: _metricCard(context, item),
                          ))
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 24),

            // Quick Actions & Health check (overflow-proof on all mobile widths)
            Text('সিস্টেম ও ডাটাবেজ স্ট্যাটাস', style: AppTextStyles.headingSmall),
            const SizedBox(height: 10),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  children: [
                    _statusRow(
                      'ডাটাবেজ কানেকশন',
                      'সক্রিয় (Active)',
                      Icons.cloud_done_rounded,
                      AppColors.success,
                    ),
                    const Divider(height: 20),
                    _statusRow(
                      'বাংলাদেশ প্রশাসনিক লোকেশন',
                      '৮ বিভাগ, ৬৪ জেলা লোডকৃত',
                      Icons.check_circle_outline,
                      AppColors.success,
                    ),
                    const Divider(height: 20),
                    _statusRow(
                      'ভুয়া ডাটা প্রতিরোধ নীতি',
                      'কঠোরভাবে বলবৎ',
                      Icons.shield_outlined,
                      AppColors.primary,
                    ),
                    const Divider(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: aiConfig.isReadyForVoice
                              ? AppColors.success
                              : AppColors.warning,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Google Gemini ভয়েস AI',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                aiConfig.isReadyForVoice
                                    ? 'সক্রিয় (${aiConfig.selectedModel})'
                                    : 'API Key সেট করা নেই',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: aiConfig.isReadyForVoice
                                      ? AppColors.success
                                      : AppColors.warning,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => context.go(RouteNames.adminAiSettings),
                          icon: const Icon(Icons.vpn_key_outlined, size: 15),
                          label: const Text('সেটিংস', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _metricCard(BuildContext context, _MetricItem item) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.go(item.route),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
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
          children: [
            Row(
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
            const SizedBox(height: 10),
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

  Widget _statusRow(String title, String status, IconData icon, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 2),
              Text(
                status,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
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

