import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';

class SaveChangesBar extends StatelessWidget {
  final VoidCallback onSave;
  final VoidCallback? onReset;
  final bool isSaving;

  const SaveChangesBar({
    super.key,
    required this.onSave,
    this.onReset,
    this.isSaving = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (onReset != null) ...[
            OutlinedButton(
              onPressed: isSaving ? null : onReset,
              style: OutlinedButton.styleFrom(
                foregroundColor: BrandColors.textSecondary,
                side: const BorderSide(color: BrandColors.divider),
              ),
              child: const Text('Reset'),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: FilledButton(
              onPressed: isSaving ? null : onSave,
              style: FilledButton.styleFrom(
                backgroundColor: BrandColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

