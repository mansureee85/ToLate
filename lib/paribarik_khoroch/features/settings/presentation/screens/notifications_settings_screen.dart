import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../permissions/presentation/widgets/office_access_guard.dart';

class NotificationsSettingsScreen extends StatelessWidget {
  const NotificationsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = finance.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Reminders')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Enable All Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('FCM & Local Reminders for financial due dates'),
            value: settings.notificationsEnabled,
            onChanged: (val) {
              finance.updateSettings(settings.copyWith(notificationsEnabled: val));
            },
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Reminder Events (Section 31.2 & 50)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textSecondary)),
          ),
          SwitchListTile(
            title: const Text('BRAC Bank Loan Due Reminder'),
            subtitle: const Text('Remind before monthly installment deduction'),
            value: settings.loanReminderEnabled,
            onChanged: settings.notificationsEnabled
                ? (val) => finance.updateSettings(settings.copyWith(loanReminderEnabled: val))
                : null,
          ),
          SwitchListTile(
            title: const Text('ক্রেডিট কার্ড বিল অ্যালার্ম (মেঘনা ও ব্র্যাক)'),
            subtitle: const Text('বিল জেনারেট (২১/২২ তারিখ) + ঠিক ১৫ দিন পর শেষ তারিখে ব্যাকগ্রাউন্ড অ্যালার্ম'),
            value: settings.cardReminderEnabled,
            onChanged: settings.notificationsEnabled
                ? (val) => finance.updateSettings(settings.copyWith(cardReminderEnabled: val))
                : null,
          ),
          SwitchListTile(
            title: const Text('স্কুল ফি অ্যালার্ম (সামিয়া ও সারিয়া)'),
            subtitle: const Text('প্রতি মাসের ১–১০ তারিখ, সকাল ৮টা থেকে দুপুর ১২টা (১ ঘণ্টা পর পর)'),
            value: settings.schoolFeeAlarmEnabled,
            onChanged: settings.notificationsEnabled
                ? (val) => finance.updateSettings(settings.copyWith(schoolFeeAlarmEnabled: val))
                : null,
          ),
          SwitchListTile(
            title: const Text('ইন্টারনেট / ওয়াইফাই বিল অ্যালার্ম (৳৫০০)'),
            subtitle: const Text('প্রতি মাসের ১–৫ তারিখ, নিয়মিত ব্যাকগ্রাউন্ড অ্যালার্ম (সকাল ৯টা, দুপুর ১টা, সন্ধ্যা ৭টা)'),
            value: settings.internetBillAlarmEnabled,
            onChanged: settings.notificationsEnabled
                ? (val) => finance.updateSettings(settings.copyWith(internetBillAlarmEnabled: val))
                : null,
          ),
          if (OfficeAccessGuard.hasOfficeAccess(context)) ...[
            SwitchListTile(
              title: const Text('Office Reimbursement Follow-up'),
              subtitle: const Text('Alert if an office claim is pending for more than 7 days'),
              value: settings.reimbursementReminderEnabled,
              onChanged: settings.notificationsEnabled
                  ? (val) => finance.updateSettings(settings.copyWith(reimbursementReminderEnabled: val))
                  : null,
            ),
            SwitchListTile(
              title: const Text('Monthly Office Meal Settlement'),
              subtitle: const Text('Monthly reminder to reconcile office meal expenses'),
              value: settings.mealReminderEnabled,
              onChanged: settings.notificationsEnabled
                  ? (val) => finance.updateSettings(settings.copyWith(mealReminderEnabled: val))
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

