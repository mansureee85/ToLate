import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/notifications/internet_bill_alarm_scheduler.dart';
import '../../../../shared/controllers/finance_provider.dart';

class InternetBillAlertBanner extends StatelessWidget {
  final FinanceProvider finance;
  final DateTime? currentDate;

  const InternetBillAlertBanner({
    super.key,
    required this.finance,
    this.currentDate,
  });

  @override
  Widget build(BuildContext context) {
    if (!finance.settings.notificationsEnabled ||
        !finance.settings.internetBillAlarmEnabled) {
      return const SizedBox.shrink();
    }

    final now = currentDate ?? DateTime.now();
    if (!InternetBillAlarmScheduler.isWithinAlertWindow(now)) {
      return const SizedBox.shrink();
    }
    if (finance.isInternetBillPaidForMonth(now)) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F7FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.cyan.shade700, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.cyan.withOpacity(0.15),
                child: Icon(Icons.wifi, color: Colors.cyan.shade800, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ইন্টারনেট / ওয়াইফাই বিল (৳৫০০)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.cyan.shade900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'ইন্টারনেট বিল পেমেন্ট করেছেন কি? • শেষ তারিখ: ৫ তারিখ',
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
                onPressed: () => finance.markInternetBillPaidForMonth(now),
                child: const Text('পরিশোধিত', style: TextStyle(fontSize: 12)),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.cyan.shade800,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                ),
                onPressed: () => Navigator.pushNamed(context, AppRoutes.addExpense),
                child: const Text('বিল দিন', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
