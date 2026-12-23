import 'package:flutter/material.dart';
import '../../../../../core/constants/brand_colors.dart';

class ExpenseDetailEntryInfoCard extends StatelessWidget {
  final String enteredBy;
  final DateTime createdAt;

  const ExpenseDetailEntryInfoCard({
    super.key,
    required this.enteredBy,
    required this.createdAt,
  });

  @override
  Widget build(BuildContext context) {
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
          const Text('Entry Info', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: BrandColors.textSecondary)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Entered By', style: TextStyle(fontSize: 13, color: BrandColors.textSecondary)),
              Text(enteredBy, style: const TextStyle(fontSize: 13)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Created At', style: TextStyle(fontSize: 13, color: BrandColors.textSecondary)),
              Text(createdAt.toString().substring(0, 16), style: const TextStyle(fontSize: 12, color: BrandColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}

