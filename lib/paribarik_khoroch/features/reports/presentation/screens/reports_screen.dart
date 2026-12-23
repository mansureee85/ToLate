import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../services/monthly_pdf_report_service.dart';
import '../widgets/export_report_sheet.dart';
import '../../../permissions/presentation/widgets/office_access_guard.dart';
import '../../../permissions/presentation/widgets/admin_access_guard.dart';
import '../../../dashboard/presentation/widgets/financial_summary_card.dart';
import '../../../dashboard/presentation/widgets/this_month_summary_card.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final hasOffice = OfficeAccessGuard.hasOfficeAccess(context);
    final hasAdmin = AdminAccessGuard.hasAdminAccess(context);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('রিপোর্ট (Reports)'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: const Icon(Icons.chevron_left), onPressed: finance.previousMonth),
                Text(
                  DateFormatter.formatMonthYear(finance.selectedDate).toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                IconButton(icon: const Icon(Icons.chevron_right), onPressed: finance.nextMonth),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700, padding: const EdgeInsets.symmetric(vertical: 11)),
                    icon: const Icon(Icons.picture_as_pdf, size: 18),
                    label: const Text('Export PDF'),
                    onPressed: () => ExportReportSheet.show(context, isExcel: false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700, padding: const EdgeInsets.symmetric(vertical: 11)),
                    icon: const Icon(Icons.table_chart, size: 18),
                    label: const Text('Export Excel'),
                    onPressed: () => ExportReportSheet.show(context, isExcel: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: const Text('মাসিক সামারি PDF প্রিভিউ ও শেয়ার', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              onPressed: () => MonthlyPdfReportService.openPreview(context, finance),
            ),
            const SizedBox(height: 12),
            ThisMonthSummaryCard(
              income: finance.thisMonthIncome,
              expense: finance.thisMonthRegularExpense,
              loanPayment: finance.thisMonthLoanPayment,
              cardPayment: finance.thisMonthCardPayment,
              reimbursementReceived: finance.thisMonthReimbursementReceived,
              officeExpense: finance.thisMonthOfficeExpense,
              showOffice: hasOffice,
            ),
            const SizedBox(height: 10),
            FinancialSummaryCard(
              moneyIHave: finance.totalMoneyIHave,
              moneyIOwe: finance.totalMoneyIOwe,
              othersOweMe: hasOffice
                  ? finance.totalMoneyOthersOweMe
                  : finance.totalMoneyOthersOweMe - finance.pendingOfficeReimbursement,
              netPosition: hasOffice
                  ? finance.netFinancialPosition
                  : (finance.totalMoneyIHave + (finance.totalMoneyOthersOweMe - finance.pendingOfficeReimbursement)) - finance.totalMoneyIOwe,
            ),
            const SizedBox(height: 14),
            _buildNavTile(
              context,
              title: 'Visual Charts & Trends',
              subtitle: 'Pie, bar, grouped comparison & monthly trend charts',
              icon: Icons.pie_chart,
              color: Colors.purple,
              onTap: () => Navigator.pushNamed(context, AppRoutes.charts),
            ),
            const SizedBox(height: 8),
            _buildNavTile(
              context,
              title: 'Item & Category Comparisons',
              subtitle: 'Item-wise difference, percentage changes vs last month',
              icon: Icons.compare_arrows,
              color: AppColors.primary,
              onTap: () => Navigator.pushNamed(context, AppRoutes.expenseComparison),
            ),
            if (hasAdmin) ...[
              const SizedBox(height: 8),
              _buildNavTile(
                context,
                title: 'Family Profiles (সদস্যদের প্রোফাইল ও PDF)',
                subtitle: 'সামিয়া, সারমিন, সারিয়া ও মানসুর রহমানের দিন/সপ্তাহ/মাসের খরচ ও স্টেটমেন্ট PDF',
                icon: Icons.badge_outlined,
                color: Colors.teal,
                onTap: () => Navigator.pushNamed(context, AppRoutes.familyProfiles),
              ),
            ],
            const SizedBox(height: 8),
            _buildNavTile(
              context,
              title: 'Person-wise Comparison',
              subtitle: 'Sarmin, Samia, Saria, Mansur, Mayaz, Abba, Vatija breakdown',
              icon: Icons.people,
              color: AppColors.secondary,
              onTap: () => Navigator.pushNamed(context, AppRoutes.personComparison),
            ),
            const SizedBox(height: 8),
            _buildNavTile(
              context,
              title: 'Payment Source & Method Analysis',
              subtitle: 'Cash vs Pubali Bank vs BRAC/Meghna card vs Sarmin',
              icon: Icons.credit_card,
              color: AppColors.cardIndigo,
              onTap: () => Navigator.pushNamed(context, AppRoutes.sourceAnalysis),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildNavTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.12),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
