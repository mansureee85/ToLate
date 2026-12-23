import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/member_profile_stats.dart';

class ProfileStatsSummaryCard extends StatelessWidget {
  final MemberProfileStats stats;
  final String periodLabel;

  const ProfileStatsSummaryCard({
    super.key,
    required this.stats,
    required this.periodLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(periodLabel, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
              Text('${stats.transactionCount} টি এন্ট্রি', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('মোট খরচ', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  Text(
                    CurrencyFormatter.format(stats.totalSpent),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.expenseRed),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('দৈনিক গড়', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  Text(
                    CurrencyFormatter.format(stats.dailyAverage),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
