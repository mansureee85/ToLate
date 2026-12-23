import 'package:flutter/material.dart';
import '../../../../../core/constants/brand_colors.dart';

class ExpenseDetailActionButtons extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  const ExpenseDetailActionButtons({
    super.key,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit, size: 16),
            label: const Text('Edit'),
            style: OutlinedButton.styleFrom(
              foregroundColor: BrandColors.primary,
              side: const BorderSide(color: BrandColors.primary),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onDuplicate,
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Duplicate'),
            style: OutlinedButton.styleFrom(
              foregroundColor: BrandColors.textPrimary,
              side: const BorderSide(color: BrandColors.divider),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 16),
            label: const Text('Delete'),
            style: OutlinedButton.styleFrom(
              foregroundColor: BrandColors.danger,
              side: const BorderSide(color: BrandColors.danger),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }
}

