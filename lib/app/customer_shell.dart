import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/constants/property_enums.dart';
import '../core/localization/app_localizations.dart';
import '../core/services/admin_app_config_service.dart';
import '../core/widgets/app_logo.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/community_members_repository.dart';
import '../data/repositories/property_repository.dart';
import '../data/repositories/tenant_residence_repository.dart';
import '../paribarik_khoroch/app/app.dart';
import 'app_colors.dart';
import 'route_names.dart';

class CustomerShell extends StatefulWidget {
  final Widget child;

  const CustomerShell({super.key, required this.child});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  DateTime? _lastBackPressedAt;
  bool _residenceGateDismissedThisSession = false;

  void _handleShellBackPress(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;

    // 1. If inside Family Finance nested app and it has inner pages, pop them first.
    if (location.startsWith(RouteNames.familyFinance)) {
      final innerNav = ParibarikKhorochApp.activeNavigatorKey?.currentState;
      if (innerNav != null && innerNav.canPop()) {
        innerNav.pop();
        return;
      }
    }

    // 2. If on any non-Home tab (Post, Finance, Mess Meal, Saved, Profile), return to Home.
    if (location != RouteNames.home) {
      context.go(RouteNames.home);
      return;
    }

    // 3. On Home tab: require double-back within 2 seconds to exit cleanly.
    final now = DateTime.now();
    if (_lastBackPressedAt == null ||
        now.difference(_lastBackPressedAt!) > const Duration(seconds: 2)) {
      _lastBackPressedAt = now;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(
              context.trRead(
                'অ্যাপ বন্ধ করতে আবার ব্যাক চাপুন',
                'Press back again to exit',
              ),
            ),
          ),
        );
      return;
    }
    SystemNavigator.pop();
  }

  bool _isMessMode(BuildContext context) {
    try {
      final user = context.watch<AuthRepository>().currentUser;
      if (user == null) return false;
      return user.roles.contains(UserRole.messBoarder);
    } catch (_) {
      return false;
    }
  }

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith(RouteNames.postProperty)) return 1;
    if (location.startsWith(RouteNames.familyFinance) ||
        location.startsWith(RouteNames.messMealManager)) {
      return 2;
    }
    if (location.startsWith(RouteNames.shiftingServices) ||
        location.startsWith(RouteNames.kindergartenHub) ||
        location.startsWith(RouteNames.wifiIspHub) ||
        location.startsWith(RouteNames.compareProperties)) {
      return 3;
    }
    if (location.startsWith(RouteNames.profile)) return 4;
    return 0;
  }

  void _showMembersDirectorySheet(BuildContext context) {
    final currentUid = context.read<AuthRepository>().currentUser?.id;
    context.read<CommunityMembersRepository>().startListening(currentUid);

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Consumer<CommunityMembersRepository>(
        builder: (ctx, repo, _) {
          final members = repo.members.where((m) => m.id != currentUid).toList();
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            maxChildSize: 0.92,
            minChildSize: 0.45,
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
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.people_outline_rounded, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ctx.tr('সদস্য ও ইউজার ডিরেক্টরি (${members.length})', 'Members Directory (${members.length})'),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: members.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              ctx.tr('নতুন ভাড়াটিয়া ও মালিক যুক্ত হলে এখানে সবার প্রোফাইল দেখতে পারবেন।', 'Other members will appear here as they join ToLate.'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollCtrl,
                          itemCount: members.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, indent: 68),
                          itemBuilder: (_, idx) {
                            final m = members[idx];
                            final name = (m.displayName ?? 'ব্যবহারকারী').trim();
                            final roles = m.roles.map((r) => r.labelBn).join(', ');
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.primaryLight,
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : 'U',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                                ),
                              ),
                              title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                              subtitle: Text(roles, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                              trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                              onTap: () {
                                Navigator.pop(ctx);
                                context.push('/user/${m.id}');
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

  void _showLocalServicesSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ctx.borderCol,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                ctx.tr('এলাকার সার্ভিসসমূহ', 'Local Services'),
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: ctx.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                ctx.tr('প্রয়োজনীয় সার্ভিস সিলেক্ট করুন', 'Choose a service to open'),
                style: TextStyle(fontSize: 12, color: ctx.textSecondary),
              ),
              const SizedBox(height: 12),
              _ServiceMenuTile(
                icon: Icons.school_rounded,
                color: const Color(0xFF4F46E5),
                title: ctx.tr('টিউশন টিচার ও কোচিং হাব + রিভিউ', 'Tutor & Coaching Hub + Reviews'),
                subtitle: ctx.tr('হোম টিউটর, কোচিং বিজ্ঞাপন ও অভিভাবক/স্টুডেন্ট রিভিউ দেখুন ও দিন', 'Find tutors, coachings & honest parent/student reviews'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(RouteNames.tutorCoachingHub);
                },
              ),
              _ServiceMenuTile(
                icon: Icons.local_hospital_rounded,
                color: const Color(0xFFDC2626),
                title: ctx.tr('হাসপাতাল ওয়ার্ড গাইড (রাজশাহী মেডিকেলসহ)', 'Hospital Indoor Ward Guide'),
                subtitle: ctx.tr('ধাপে ধাপে ওয়ার্ড খুঁজুন (যেমন ৩০ নং ওয়ার্ড) ও নতুন তথ্য যোগ করুন', 'Step-by-step indoor ward guide & community map'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(RouteNames.hospitalWayfinder);
                },
              ),
              _ServiceMenuTile(
                icon: Icons.mosque_outlined,
                color: const Color(0xFF4F46E5),
                title: ctx.tr('স্মার্ট লোকেশন রিমাইন্ডার ও মসজিদ সাইলেন্ট', 'Smart Location Reminders & Mosque Silent'),
                subtitle: ctx.tr('অফিস/বাসায় প্রতি ঘণ্টার অ্যালার্ম ও মসজিদে অটো-সাইলেন্ট', 'Hourly Office/Home checklists & Mosque auto-silent'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(RouteNames.locationReminders);
                },
              ),
              _ServiceMenuTile(
                icon: Icons.local_shipping_outlined,
                color: const Color(0xFFEA580C),
                title: ctx.tr('বাসা বদল সার্ভিস (পিকআপ ভ্যান ও টিম)', 'House Shifting & Pickup Vans'),
                subtitle: ctx.tr('ভ্যান ভাড়া, শিফটিং টিম ও রেটিং দেখুন', 'Find pickup vans, shifting teams & ratings'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(RouteNames.shiftingServices);
                },
              ),
              _ServiceMenuTile(
                icon: Icons.school_outlined,
                color: const Color(0xFF0F766E),
                title: ctx.tr('কিন্ডারগার্টেন আলোচনা ও রেটিং', 'Kindergarten Discussions'),
                subtitle: ctx.tr('এলাকার স্কুলের ভালো-মন্দ দিক জানুন', 'Explore local schools & parent reviews'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(RouteNames.kindergartenHub);
                },
              ),
              _ServiceMenuTile(
                icon: Icons.wifi_rounded,
                color: const Color(0xFF0284C7),
                title: ctx.tr('WiFi / ISP সার্ভিস ও রেটিং', 'WiFi / ISP Service Ratings'),
                subtitle: ctx.tr('এলাকার ইন্টারনেট স্পিড ও সার্ভিস রিভিউ', 'Check local ISP speed & support ratings'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(RouteNames.wifiIspHub);
                },
              ),
              _ServiceMenuTile(
                icon: Icons.compare_arrows_rounded,
                color: const Color(0xFF7C3AED),
                title: ctx.tr('বাসা তুলনা করুন', 'Compare Properties'),
                subtitle: ctx.tr('পছন্দের বাসাগুলো পাশাপাশি তুলনা করুন', 'Compare saved flats side by side'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(RouteNames.compareProperties);
                },
              ),
              _ServiceMenuTile(
                icon: Icons.people_outline_rounded,
                color: const Color(0xFF0D9488),
                title: ctx.tr('সদস্য ও ইউজার খুঁজুন (Members)', 'Community Members Directory'),
                subtitle: ctx.tr('অন্য ভাড়াটিয়া ও মালিকদের প্রোফাইল দেখুন ও চ্যাট করুন', 'View other members profiles & chat directly'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showMembersDirectorySheet(context);
                },
              ),
              _ServiceMenuTile(
                icon: Icons.favorite_border_rounded,
                color: Colors.pinkAccent,
                title: ctx.tr('সংরক্ষিত বাসাসমূহ', 'Saved Properties'),
                subtitle: ctx.tr('আপনার পছন্দের সেভ করা বাসাগুলো দেখুন', 'View your favorited homes & flats'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.go(RouteNames.saved);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onItemTapped(int index, BuildContext context, bool isMessMode) {
    switch (index) {
      case 0:
        context.go(RouteNames.home);
        break;
      case 1:
        context.go(RouteNames.postProperty);
        break;
      case 2:
        context.go(isMessMode ? RouteNames.messMealManager : RouteNames.familyFinance);
        break;
      case 3:
        _showLocalServicesSheet(context);
        break;
      case 4:
        context.go(RouteNames.profile);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMessMode = _isMessMode(context);
    final currentIndex = _calculateSelectedIndex(context);
    final isDesktop = MediaQuery.of(context).size.width >= 800;

    final financeIcon = isMessMode
        ? Icons.restaurant_menu_outlined
        : Icons.account_balance_wallet_outlined;
    final financeSelectedIcon = isMessMode
        ? Icons.restaurant_menu_rounded
        : Icons.account_balance_wallet_rounded;
    final financeLabel = isMessMode
        ? context.tr('মিল হিসাব', 'Mess Meal')
        : context.tr('খরচ হিসাব', 'Expenses');

    if (isDesktop) {
      return Scaffold(
        backgroundColor: context.scaffoldBg,
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: context.cardBg,
              selectedIndex: currentIndex,
              onDestinationSelected: (idx) => _onItemTapped(idx, context, isMessMode),
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppLogo(size: 32, showShadow: false),
                    const SizedBox(width: 8),
                    Text(
                      'ToLate',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              destinations: [
                NavigationRailDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: Text(context.tr('হোম', 'Home')),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.add_circle_outline),
                  selectedIcon: const Icon(Icons.add_circle),
                  label: Text(context.tr('পোস্ট', 'Post')),
                ),
                NavigationRailDestination(
                  icon: Icon(financeIcon),
                  selectedIcon: Icon(financeSelectedIcon),
                  label: Text(financeLabel),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.grid_view_outlined),
                  selectedIcon: const Icon(Icons.grid_view_rounded),
                  label: Text(context.tr('সার্ভিস', 'Services')),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.person_outline_rounded),
                  selectedIcon: const Icon(Icons.person_rounded),
                  label: Text(context.tr('প্রোফাইল', 'Profile')),
                ),
              ],
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: widget.child,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final authUser = context.watch<AuthRepository>().currentUser;
    final residenceRepo = context.watch<TenantResidenceRepository>();
    final propRepo = context.watch<PropertyRepository>();
    final adminAppCfg = context.watch<AdminAppConfigService>();
    final needsResidenceSetup = adminAppCfg.enableResidencePrompt &&
        authUser != null &&
        authUser.adminRole == null &&
        residenceRepo.getResidenceForTenant(authUser.id) == null &&
        propRepo.getBuildingsForOwner(authUser.id).isEmpty;

    final mobileScaffold = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleShellBackPress(context);
      },
      child: Scaffold(
        body: widget.child,
        bottomNavigationBar: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: (idx) => _onItemTapped(idx, context, isMessMode),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: context.tr('হোম', 'Home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.add_circle_outline, color: AppColors.accent, size: 26),
              selectedIcon: const Icon(Icons.add_circle, color: AppColors.accent, size: 26),
              label: context.tr('পোস্ট', 'Post'),
            ),
            NavigationDestination(
              icon: Icon(financeIcon, color: AppColors.primary),
              selectedIcon: Icon(financeSelectedIcon, color: AppColors.primary),
              label: financeLabel,
            ),
            NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              selectedIcon: const Icon(Icons.grid_view_rounded),
              label: context.tr('সার্ভিস', 'Services'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(Icons.person_rounded),
              label: context.tr('প্রোফাইল', 'Profile'),
            ),
          ],
        ),
      ),
    );

    if (!needsResidenceSetup || _residenceGateDismissedThisSession) {
      return mobileScaffold;
    }

    return Stack(
      children: [
        AbsorbPointer(child: mobileScaffold),
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
            child: Container(
              color: const Color(0xFF0F172A).withValues(alpha: 0.42),
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 420),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(22),
                    border: context.isDark
                        ? Border.all(color: context.borderCol)
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: context.primaryTint,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.home_work_rounded,
                              color: Theme.of(context).colorScheme.primary,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr(
                                    'বর্তমান বাসার তথ্য যুক্ত করুন',
                                    'Add Your Home Details',
                                  ),
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: context.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  context.tr(
                                    'শুরু করার আগে আবশ্যক ধাপ',
                                    'Required step before continuing',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.tr(
                          'আপনি বর্তমানে কোন বাসায় বা এলাকায় থাকেন তার বিস্তারিত (বিভাগ, জেলা, এলাকা, বাসার নাম/নম্বর ও রুমের বিবরণ) যুক্ত করুন। তথ্য সংরক্ষণ করলেই পুরো অ্যাপ আনলক হয়ে যাবে।',
                          'Please add your current home/residence details (area, house name/number & room info). Saving unlocks the full app immediately.',
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: context.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          icon: const Icon(Icons.add_location_alt_rounded, size: 20),
                          label: Text(
                            context.tr('বাসার তথ্য দিন', 'Add Residence Details'),
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          onPressed: () => context.push(RouteNames.currentResidence),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => setState(
                                () => _residenceGateDismissedThisSession = true,
                              ),
                              child: Text(
                                context.tr('পরে দেব', 'Skip for now'),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 18,
                            color: Colors.grey.shade300,
                          ),
                          Expanded(
                            child: TextButton.icon(
                              icon: const Icon(
                                Icons.logout_rounded,
                                size: 16,
                                color: AppColors.error,
                              ),
                              label: Text(
                                context.tr('লগআউট', 'Log Out'),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.error,
                                ),
                              ),
                              onPressed: () async {
                                await context.read<AuthRepository>().logout();
                                if (context.mounted) {
                                  context.go(RouteNames.loginPhone);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ServiceMenuTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ServiceMenuTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: color, size: 21),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: context.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 11.5, color: context.textSecondary),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: context.textMuted),
    );
  }
}
