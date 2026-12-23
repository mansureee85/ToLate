import 'package:flutter/material.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';

class OfficeExpenseSummaryCard extends StatelessWidget {
  final DateTime selectedDate;
  final double totalOfficeExpense;
  final double reimbursableExpense;
  final double pendingReimbursement;
  final double mealExpense;
  final double personalExpense;
  final VoidCallback onViewDetails;

  const OfficeExpenseSummaryCard({
    super.key,
    required this.selectedDate,
    required this.totalOfficeExpense,
    required this.reimbursableExpense,
    required this.pendingReimbursement,
    required this.mealExpense,
    required this.personalExpense,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final monthLabel = DateFormatter.formatMonthYear(selectedDate);

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE0F2F1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00897B).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.business,
                        size: 18,
                        color: Color(0xFF00897B),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Office Expense — $monthLabel',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF00897B),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF374151),
                  ),
                ),
                Text(
                  CurrencyFormatter.format(totalOfficeExpense),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00897B),
                  ),
                ),
              ],
            ),
            const Divider(height: 18, color: Color(0xFFE5E7EB)),

            // Breakdown
            _buildBreakdownRow(
              label: 'Reimbursable:',
              amount: reimbursableExpense,
              color: const Color(0xFF2563EB),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 18, bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pending:',
                    style: TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
                  ),
                  Text(
                    CurrencyFormatter.format(pendingReimbursement),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                ],
              ),
            ),
            _buildBreakdownRow(
              label: 'Meal & Bazar:',
              amount: mealExpense,
              color: const Color(0xFFD97706),
            ),
            _buildBreakdownRow(
              label: 'Personal (Snacks/Tea):',
              amount: personalExpense,
              color: const Color(0xFF059669),
            ),
            const SizedBox(height: 10),

            // View Details Button
            InkWell(
              onTap: onViewDetails,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDFA),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFCCFBF1)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'View Details',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF00897B),
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward,
                      size: 14,
                      color: Color(0xFF00897B),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownRow({
    required String label,
    required double amount,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                '─ ',
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
              ),
            ],
          ),
          Text(
            CurrencyFormatter.format(amount),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

