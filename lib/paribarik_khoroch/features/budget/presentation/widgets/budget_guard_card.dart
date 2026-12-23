import 'package:flutter/material.dart';
import '../../domain/models/budget_health_report.dart';

class BudgetGuardCard extends StatelessWidget {
  final BudgetHealthReport report;
  final VoidCallback onSetupBudget;

  const BudgetGuardCard({
    super.key,
    required this.report,
    required this.onSetupBudget,
  });

  @override
  Widget build(BuildContext context) {
    final hasBudget = report.totalBudget > 0;
    final (cardBorder, cardBg, badgeColor, icon) = switch (report.status) {
      BudgetStatus.safe => (
          const Color(0xFF86EFAC),
          const Color(0xFFF0FDF4),
          const Color(0xFF15803D),
          Icons.verified_user_outlined,
        ),
      BudgetStatus.warning => (
          const Color(0xFFFDE047),
          const Color(0xFFFEFCE8),
          const Color(0xFFA16207),
          Icons.warning_amber_rounded,
        ),
      BudgetStatus.danger => (
          const Color(0xFFFCA5A5),
          const Color(0xFFFEF2F2),
          const Color(0xFFB91C1C),
          Icons.alarm,
        ),
    };

    if (!hasBudget) {
      return InkWell(
        onTap: onSetupBudget,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cardBorder, width: 1.2),
          ),
          child: Row(
            children: [
              Icon(Icons.shield_outlined, color: badgeColor, size: 22),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'মাসিক বাজেট সেট করুন',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1F2937)),
                ),
              ),
              Text(
                'সেট করুন',
                style: TextStyle(fontSize: 12, color: badgeColor, fontWeight: FontWeight.bold),
              ),
              Icon(Icons.chevron_right, size: 18, color: badgeColor),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cardBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: badgeColor, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  report.statusHeadline,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: badgeColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              InkWell(
                onTap: onSetupBudget,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('পরিবর্তন', style: TextStyle(fontSize: 12, color: badgeColor, fontWeight: FontWeight.bold)),
                    Icon(Icons.chevron_right, size: 16, color: badgeColor),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '৳ ${report.safeDailySpendingLimit.toStringAsFixed(0)} / দিন',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: badgeColor),
              ),
              Text(
                '${report.daysLeftInMonth} দিন বাকি',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF374151)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'দৈনিক: ৳${report.regularSpent.toStringAsFixed(0)}  •  বড় বাজার: ৳${report.megaBazarSpent.toStringAsFixed(0)}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF4B5563)),
          ),
        ],
      ),
    );
  }
}
