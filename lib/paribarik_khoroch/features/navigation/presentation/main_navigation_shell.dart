import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/constants/app_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/controllers/finance_provider.dart';
import '../../dashboard/presentation/screens/dashboard_screen.dart';
import '../../dashboard/presentation/screens/sarmin_dashboard_screen.dart';
import '../../reports/presentation/screens/reports_screen.dart';
import '../../settings/presentation/screens/settings_screen.dart';
import '../../smart_location/presentation/screens/smart_location_screen.dart';
import '../../smart_location/services/smart_location_service.dart';
import '../../ai/smart_entry/screens/smart_add_sheet.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    DashboardScreen(),
    SmartLocationScreen(embeddedInNav: true),
    SizedBox.shrink(), // Center + Add sheet placeholder
    ReportsScreen(),
    SettingsScreen(),
  ];

  void _onTabTapped(int index) {
    SmartLocationService.instance.refreshActiveZones();
    if (index == 2) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => const SmartAddSheet(),
      );
    } else {
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeUser = context.watch<FinanceProvider>().settings.activeUser.toLowerCase();
    if (AppConstants.isSarminLockedBuild || activeUser.contains('sarmin') || activeUser.contains('sharmin')) {
      return const SarminDashboardScreen();
    }
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: SmartLocationService.instance,
        builder: (_, _) {
          final pendingCount = SmartLocationService.instance.activeBadgePendingCount;
          return NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: _onTabTapped,
            indicatorColor: AppColors.primaryLight.withOpacity(0.18),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home, color: AppColors.primary),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: pendingCount > 0,
                  label: Text('$pendingCount'),
                  child: const Icon(Icons.location_on_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: pendingCount > 0,
                  label: Text('$pendingCount'),
                  child: const Icon(Icons.location_on, color: AppColors.primary),
                ),
                label: 'Reminder',
              ),
              NavigationDestination(
                icon: CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primary,
                  child: const Icon(Icons.add, color: Colors.white, size: 22),
                ),
                label: 'Add',
              ),
              const NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart, color: AppColors.primary),
                label: 'Reports',
              ),
              const NavigationDestination(
                icon: Icon(Icons.menu_outlined),
                selectedIcon: Icon(Icons.menu, color: AppColors.primary),
                label: 'More',
              ),
            ],
          );
        },
      ),
    );
  }
}
