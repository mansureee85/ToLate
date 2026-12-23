import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';

class BudgetAlertBanner extends StatelessWidget {
  final FinanceProvider finance;
  const BudgetAlertBanner({super.key, required this.finance});

  @override
  Widget build(BuildContext context) {
    final report = finance.budgetHealthReport;
    if (report.totalBudget <= 0) return const SizedBox.shrink();

    final pct = (report.totalSpent / report.totalBudget) * 100;
    if (pct < 80) return const SizedBox.shrink();

    final isOver = pct >= 100;
    final bg = isOver ? const Color(0xFFFFEBEE) : const Color(0xFFFFF8E1);
    final border = isOver ? Colors.red.shade300 : Colors.amber.shade400;
    final accent = isOver ? Colors.red.shade800 : Colors.orange.shade900;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.pushNamed(context, AppRoutes.budgetSetup),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(isOver ? Icons.warning_amber_rounded : Icons.trending_up, color: accent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOver
                          ? 'মাসিক বাজেট ছাড়িয়ে গেছে (${pct.toStringAsFixed(0)}%)'
                          : 'মাসিক বাজেটের ${pct.toStringAsFixed(0)}% খরচ হয়ে গেছে',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: accent),
                    ),
                    Text(
                      'খরচ: ${CurrencyFormatter.format(report.totalSpent)} / বাজেট: ${CurrencyFormatter.format(report.totalBudget)}',
                      style: TextStyle(fontSize: 11.5, color: accent.withOpacity(0.85)),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: accent, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
