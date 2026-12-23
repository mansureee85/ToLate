import 'package:flutter/material.dart';
import '../../../../../core/constants/brand_colors.dart';

class ExpenseDetailNoteCard extends StatelessWidget {
  final String? note;

  const ExpenseDetailNoteCard({super.key, this.note});

  @override
  Widget build(BuildContext context) {
    final hasNote = note != null && note!.trim().isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BrandColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Note', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: BrandColors.textSecondary)),
          const SizedBox(height: 8),
          Text(
            hasNote ? note! : '(No note)',
            style: TextStyle(
              fontSize: 14,
              color: hasNote ? BrandColors.textPrimary : BrandColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

