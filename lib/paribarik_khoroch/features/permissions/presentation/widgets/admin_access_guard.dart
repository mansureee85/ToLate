import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../core/services/firebase_safe_helper.dart';
import '../../data/models/user_role_model.dart';
import 'access_denied_screen.dart';

class AdminAccessGuard extends StatelessWidget {
  final Widget child;

  const AdminAccessGuard({super.key, required this.child});

  static bool hasAdminAccess(BuildContext context) {
    try {
      final finance = context.read<FinanceProvider>();
      final activeUser = finance.settings.activeUser;
      final roleModel = UserRoleModel.forUser(activeUser);
      if (!roleModel.isAdmin || roleModel.isSarmin) {
        return false;
      }
    } catch (_) {}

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

    if (!roleModel.isAdmin || roleModel.isSarmin) {
      return const AccessDeniedScreen();
    }

    return child;
  }
}

