import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../core/services/firebase_safe_helper.dart';
import '../../data/models/user_role_model.dart';
import 'access_denied_screen.dart';

class OfficeAccessGuard extends StatelessWidget {
  final Widget child;

  const OfficeAccessGuard({super.key, required this.child});

  static bool hasOfficeAccess(BuildContext context) {
    // 1. Check local active user from FinanceProvider
    try {
      final finance = context.read<FinanceProvider>();
      final activeUser = finance.settings.activeUser;
      final roleModel = UserRoleModel.forUser(activeUser);
      if (!roleModel.canAccessOffice) {
        return false;
      }
    } catch (_) {}

    // 2. Check Firebase token claims if user is logged in with Firebase
    try {
      final user = FirebaseSafeHelper.auth?.currentUser;
      if (user != null) {
        final email = user.email?.toLowerCase() ?? '';
        final name = user.displayName?.toLowerCase() ?? '';
        if (name.contains('sarmin') || name.contains('sharmin') || email.contains('sarmin')) {
          return false;
        }
      }
    } catch (_) {}

    return true;
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final activeUser = finance.settings.activeUser;
    final roleModel = UserRoleModel.forUser(activeUser);

    if (!roleModel.canAccessOffice) {
      return const AccessDeniedScreen();
    }

    return child;
  }
}

