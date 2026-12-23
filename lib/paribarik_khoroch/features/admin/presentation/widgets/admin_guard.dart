import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/services/firebase_safe_helper.dart';
import '../../domain/entities/admin_role.dart';
import '../../data/repositories/admin_config_repository.dart';

class AdminGuard extends StatelessWidget {
  final Widget child;
  final bool requireSuperAdmin;

  const AdminGuard({
    super.key,
    required this.child,
    this.requireSuperAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _hasAccess(context),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (snapshot.data != true) {
          return const AdminUnauthorizedScreen();
        }
        return child;
      },
    );
  }

  Future<bool> _hasAccess(BuildContext context) async {
    // 1. Check local active profile in finance provider (Mansur Rahman is initial Super Admin per Section 1.2)
    try {
      final finance = context.read<FinanceProvider>();
      final activeUser = finance.settings.activeUser;
      if (activeUser.toLowerCase().contains('sarmin') || activeUser.toLowerCase().contains('sharmin')) {
        return false; // Sarmin has no admin access
      }
      if (activeUser == 'Mansur Rahman' || activeUser.toLowerCase().contains('mansur')) {
        return true; // Super Admin access granted
      }
    } catch (_) {}

    // 2. Check Firebase Auth if logged in
    try {
      final user = FirebaseSafeHelper.auth?.currentUser;
      if (user != null) {
        final repo = AdminConfigRepository();
        final admins = await repo.getAdmins();
        final admin = admins.firstWhere(
          (a) => a.userId == user.uid || a.email == user.email,
          orElse: () => AdminUser(
            userId: '',
            email: '',
            displayName: '',
            role: AdminRoleType.user,
            addedAt: DateTime(2000),
            addedBy: '',
            isActive: false,
          ),
        );
        if (admin.isActive) {
          if (requireSuperAdmin) return admin.isSuperAdmin;
          return admin.isAdminOrSuper;
        }
      }
    } catch (_) {}

    return false;
  }
}

class AdminUnauthorizedScreen extends StatelessWidget {
  const AdminUnauthorizedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Access Restricted')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.gpp_bad, size: 72, color: BrandColors.danger),
              const SizedBox(height: 20),
              const Text(
                'Unauthorized Access',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Only authorized Admins can access this panel.\nশুধুমাত্র অ্যাডমিনগণ এই সেকশনে প্রবেশ করতে পারবেন।',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, height: 1.4),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(backgroundColor: BrandColors.primary),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
