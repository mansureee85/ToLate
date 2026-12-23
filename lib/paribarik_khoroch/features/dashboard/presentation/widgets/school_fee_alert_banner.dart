import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/notifications/school_fee_alarm_scheduler.dart';
import '../../../../shared/controllers/finance_provider.dart';

class SchoolFeeAlertBanner extends StatelessWidget {
  final FinanceProvider finance;
  final DateTime? currentDate;

  const SchoolFeeAlertBanner({
    super.key,
    required this.finance,
    this.currentDate,
  });

  @override
  Widget build(BuildContext context) {
    if (!finance.settings.notificationsEnabled ||
        !finance.settings.schoolFeeAlarmEnabled) {
      return const SizedBox.shrink();
    }

    final now = currentDate ?? DateTime.now();
    if (!SchoolFeeAlarmScheduler.isWithinAlertWindow(now)) {
      return const SizedBox.shrink();
    }
    if (finance.isSchoolFeePaidForMonth(now)) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade600, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.orange.withOpacity(0.15),
                child: Icon(Icons.alarm_on, color: Colors.orange.shade800, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'স্কুল ফি অ্যালার্ম: সামিয়া ও সারিয়া',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.orange.shade900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'সামিয়া ও সারিয়ার স্কুল ফি দিয়েছেন কি? • ১–১০ তারিখ (সকাল ৮টা–১২টা)',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                ),
                onPressed: () => finance.markSchoolFeePaidForMonth(now),
                child: const Text('পরিশোধিত', style: TextStyle(fontSize: 12)),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.orange.shade800,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                ),
                onPressed: () => Navigator.pushNamed(context, AppRoutes.addExpense),
                child: const Text('ফি দিন', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
