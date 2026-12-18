import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/constants/property_enums.dart';
import '../core/localization/app_localizations.dart';
import '../core/widgets/app_logo.dart';
import '../data/repositories/auth_repository.dart';
import 'app_colors.dart';
import 'route_names.dart';

class CustomerShell extends StatefulWidget {
  final Widget child;

  const CustomerShell({super.key, required this.child});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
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
    if (location.startsWith(RouteNames.saved)) return 3;
    if (location.startsWith(RouteNames.profile)) return 4;
    return 0;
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
        context.go(RouteNames.saved);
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
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: currentIndex,
              onDestinationSelected: (idx) => _onItemTapped(idx, context, isMessMode),
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppLogo(size: 32, showShadow: false),
                    SizedBox(width: 8),
                    Text(
                      'ToLate',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: AppColors.primary,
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
                  icon: const Icon(Icons.favorite_border_rounded),
                  selectedIcon: const Icon(Icons.favorite_rounded),
                  label: Text(context.tr('সংরক্ষিত', 'Saved')),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.person_outline_rounded),
                  selectedIcon: const Icon(Icons.person_rounded),
                  label: Text(context.tr('প্রোফাইল', 'Profile')),
                ),
              ],
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(child: widget.child),
          ],
        ),
      );
    }

    return Scaffold(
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
            icon: const Icon(Icons.favorite_border_rounded),
            selectedIcon: const Icon(Icons.favorite_rounded),
            label: context.tr('সংরক্ষিত', 'Saved'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: context.tr('প্রোফাইল', 'Profile'),
          ),
        ],
      ),
    );
  }
}
