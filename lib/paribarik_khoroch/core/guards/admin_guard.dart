import 'package:flutter/material.dart';
import '../../features/permissions/presentation/widgets/admin_access_guard.dart';

export '../../features/permissions/presentation/widgets/admin_access_guard.dart';

class AdminGuard extends StatelessWidget {
  final Widget child;

  const AdminGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AdminAccessGuard(child: child);
  }
}

