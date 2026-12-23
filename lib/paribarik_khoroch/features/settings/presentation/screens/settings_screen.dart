import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/brand_constants.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../permissions/presentation/widgets/office_access_guard.dart';
import '../../../permissions/presentation/widgets/admin_access_guard.dart';
import '../widgets/active_user_switcher_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Configuration')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ActiveUserSwitcherCard(finance: finance),
          const SizedBox(height: 16),
          const Text('Financial Configurations', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          _buildTile(
            context,
            title: 'Opening Balance Setup',
            subtitle: 'Set initial baseline amounts for accounts, cards and loans',
            icon: Icons.tune,
            color: AppColors.primary,
            route: AppRoutes.openingBalance,
          ),
          _buildTile(
            context,
            title: 'Backup & Restore',
            subtitle: 'Cloud snapshots, manual JSON export, restore with safety warning',
            icon: Icons.backup,
            color: Colors.green,
            route: AppRoutes.backupRestore,
          ),
          _buildTile(
            context,
            title: 'Notification Reminders',
            subtitle: 'BRAC loan due, credit card due, reimbursement and meal reminders',
            icon: Icons.notifications_active,
            color: Colors.amber.shade900,
            route: AppRoutes.notificationsSettings,
          ),
          if (AdminAccessGuard.hasAdminAccess(context))
            _buildTile(
              context,
              title: 'Family Profiles (সদস্যদের প্রোফাইল ও PDF)',
              subtitle: 'সামিয়া, শারমিন, সারিয়া ও মানসুর রহমানের ব্যক্তিগত ও অফিস খরচ এবং PDF রিপোর্ট',
              icon: Icons.badge_outlined,
              color: Colors.teal,
              route: AppRoutes.familyProfiles,
            ),
          _buildTile(
            context,
            title: 'Family Members',
            subtitle: 'Manage family member profiles and defaults',
            icon: Icons.people,
            color: AppColors.secondary,
            route: AppRoutes.manageFamily,
          ),
          _buildTile(
            context,
            title: 'Saved Custom "Other" Values',
            subtitle: 'Review and manage custom categories, items, and units',
            icon: Icons.bookmark_border,
            color: Colors.purple,
            route: AppRoutes.customOthers,
          ),
          if (OfficeAccessGuard.hasOfficeAccess(context))
            _buildTile(
              context,
              title: 'Office Management (অফিস খরচ)',
              subtitle: 'Reimbursable expenses, office meal system & personal office costs',
              icon: Icons.business,
              color: Colors.indigo,
              route: AppRoutes.officeExpense,
            ),
          _buildTile(
            context,
            title: 'About ${BrandConstants.appName}',
            subtitle: '${BrandConstants.appNameBangla} v${BrandConstants.version} • ${BrandConstants.developerName}',
            icon: Icons.info_outline,
            color: BrandColors.primary,
            route: AppRoutes.about,
          ),
          if (AdminAccessGuard.hasAdminAccess(context))
            _buildTile(
              context,
              title: 'Admin Panel (মাস্টার কন্ট্রোল)',
              subtitle: 'Dynamic branding, theme, feature flags & audit log',
              icon: Icons.admin_panel_settings,
              color: Colors.deepPurple,
              route: AppRoutes.admin,
            ),
          const SizedBox(height: 16),
          const Text('Data Management / ডাটা ব্যবস্থাপনা', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.expenseRed.withOpacity(0.12),
                child: const Icon(Icons.delete_forever, color: AppColors.expenseRed, size: 20),
              ),
              title: const Text('Reset All Data (সব মুছে নতুন শুরু)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.expenseRed)),
              subtitle: const Text('Clear all loans, receivables, and transactions for a clean start', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
              onTap: () => _confirmResetAllData(context),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmResetAllData(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Data? / সব মুছে নতুন শুরু?'),
        content: const Text(
          'This will remove all loans, debts, receivables, and transactions, and reset balances to ৳0. All pre-seeded entries will be deleted so you can input everything freshly yourself.\n\n'
          'এটি আপনার সকল ঋণ, দেনা, পাওনা এবং লেনদেন সম্পূর্ণ মুছে দেবে এবং ব্যালেন্স ০ করে দেবে যাতে আপনি নতুন করে সবকিছু নিজের মতো ইনপুট দিতে পারেন।\n\n'
          'Are you sure you want to proceed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<FinanceProvider>().clearAllData();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All data cleared! You can now start with a fresh blank state.')),
                );
              }
            },
            child: const Text('Reset Everything'),
          ),
        ],
      ),
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required String route,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.12),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
        onTap: () => Navigator.pushNamed(context, route),
      ),
    );
  }
}

