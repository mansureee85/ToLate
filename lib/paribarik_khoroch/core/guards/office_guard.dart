import 'package:flutter/material.dart';
import '../../features/permissions/presentation/widgets/office_access_guard.dart';

export '../../features/permissions/presentation/widgets/office_access_guard.dart';

class OfficeGuard extends StatelessWidget {
  final Widget child;

  const OfficeGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return OfficeAccessGuard(child: child);
  }
}

