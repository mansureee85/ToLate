import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';

class ComparisonAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onSearchTap;

  const ComparisonAppBar({
    super.key,
    this.onSearchTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text(
        'Expense Comparisons',
        style: TextStyle(
          color: BrandColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: Colors.white,
      foregroundColor: BrandColors.textPrimary,
      elevation: 0,
      actions: [
        if (onSearchTap != null)
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: onSearchTap,
          ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

