import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/route_names.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/community_members_repository.dart';

class AdminShellScreen extends StatefulWidget {
  final Widget child;

  const AdminShellScreen({super.key, required this.child});

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  DateTime? _lastBackPressedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<AuthRepository>().currentUser?.id;
      context.read<CommunityMembersRepository>().startListening(uid);
    });
  }

  void _handleAdminBackPress(BuildContext context) {
    // 1. If drawer is open on mobile, close it first
    if (_scaffoldKey.currentState?.isDrawerOpen == true) {
      Navigator.of(context).pop();
      return;
    }

    final location = GoRouterState.of(context).matchedLocation;

    // 2. If on any Admin sub-page, return cleanly to Admin Overview Dashboard
    if (location != RouteNames.adminDashboard) {
      context.go(RouteNames.adminDashboard);
      return;
    }

    // 3. On Admin Dashboard: double-back within 2 seconds to exit cleanly
    final now = DateTime.now();
    if (_lastBackPressedAt == null ||
        now.difference(_lastBackPressedAt!) > const Duration(seconds: 2)) {
      _lastBackPressedAt = now;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('অ্যাপ বন্ধ করতে আবার ব্যাক চাপুন'),
          ),
        );
      return;
    }
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthRepository>();
    final user = auth.currentUser;

    // RBAC Security Guard: Redirect if not logged in as Admin
    if (user == null || user.adminRole == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(RouteNames.loginPhone);
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final isWide = MediaQuery.of(context).size.width >= 900;
    final currentLocation = GoRouterState.of(context).matchedLocation;

    final navigationItems = [
      {'title': 'ওভারভিউ ড্যাশবোর্ড', 'icon': Icons.dashboard_rounded, 'route': RouteNames.adminDashboard},
      {'title': 'নিবন্ধিত ব্যবহারকারী', 'icon': Icons.people_alt_rounded, 'route': RouteNames.adminUsers},
      {'title': 'বিজ্ঞাপন মডারেশন', 'icon': Icons.rule_folder_rounded, 'route': RouteNames.adminListings},
      {'title': 'ভেরিফিকেশন সেন্টার', 'icon': Icons.verified_user_rounded, 'route': RouteNames.adminVerification},
      {'title': 'অভিযোগ ও রিপোর্ট কিউ', 'icon': Icons.flag_rounded, 'route': RouteNames.adminReports},
      {'title': 'লোকেশন ও এরিয়া ম্যানেজার', 'icon': Icons.location_city_rounded, 'route': RouteNames.adminLocations},
      {'title': 'অ্যাপ থিম, নাম ও লোগো', 'icon': Icons.palette_rounded, 'route': RouteNames.adminAppControl},
      {'title': 'AI ও API Key সেটিংস', 'icon': Icons.auto_awesome_rounded, 'route': RouteNames.adminAiSettings},
      {'title': 'সিকিউরিটি অডিট লগ', 'icon': Icons.history_edu_rounded, 'route': RouteNames.adminAudit},
    ];

    final sidebar = Container(
      width: 260,
      color: const Color(0xFF0F172A),
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              color: const Color(0xFF1E293B),
              child: Row(
                children: [
                  const AppLogo(size: 36, showShadow: false),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ToLate Admin',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          user.adminRole!.title,
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: navigationItems.map((item) {
                  final route = item['route'] as String;
                  final isSelected = currentLocation.startsWith(route);

                  return ListTile(
                    leading: Icon(item['icon'] as IconData, color: isSelected ? Colors.amber : Colors.white70),
                    title: Text(
                      item['title'] as String,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white70,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 13,
                      ),
                    ),
                    tileColor: isSelected ? const Color(0xFF334155) : null,
                    onTap: () {
                      if (!isWide && _scaffoldKey.currentState?.isDrawerOpen == true) {
                        Navigator.of(context).pop();
                      }
                      context.go(route);
                    },
                  );
                }).toList(),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white30),
                ),
                icon: const Icon(Icons.logout, size: 16),
                label: const Text('অ্যাডমিন লগআউট'),
                onPressed: () async {
                  await auth.logout();
                  if (context.mounted) context.go(RouteNames.loginPhone);
                },
              ),
            ),
          ],
        ),
      ),
    );

    final bodyScaffold = isWide
        ? Scaffold(
            key: _scaffoldKey,
            body: Row(
              children: [
                sidebar,
                Expanded(child: widget.child),
              ],
            ),
          )
        : Scaffold(
            key: _scaffoldKey,
            drawer: Drawer(child: sidebar),
            appBar: AppBar(
              title: const Text('ToLate Admin Panel'),
              actions: [
                if (currentLocation != RouteNames.adminDashboard)
                  IconButton(
                    icon: const Icon(Icons.dashboard_outlined),
                    tooltip: 'ড্যাশবোর্ডে ফিরুন',
                    onPressed: () => context.go(RouteNames.adminDashboard),
                  ),
              ],
            ),
            body: widget.child,
          );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleAdminBackPress(context);
      },
      child: bodyScaffold,
    );
  }
}

