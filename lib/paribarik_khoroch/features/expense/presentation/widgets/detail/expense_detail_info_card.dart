import 'package:flutter/material.dart';
import '../../../../../core/constants/brand_colors.dart';
import '../../../data/models/expense_model.dart';
import '../../utils/expense_formatter.dart';
import '../person_tag.dart';

class ExpenseDetailInfoCard extends StatelessWidget {
  final ExpenseModel expense;

  const ExpenseDetailInfoCard({super.key, required this.expense});

  Widget _buildRow(String label, Widget valueWidget) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: BrandColors.textSecondary)),
        valueWidget,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BrandColors.divider),
      ),
      child: Column(
        children: [
          _buildRow('Category', Text(expense.effectiveCategory, style: const TextStyle(fontWeight: FontWeight.w600))),
          const Divider(color: BrandColors.divider, height: 20),
          _buildRow('For Whom', PersonTag(personName: expense.effectiveForWhom)),
          const Divider(color: BrandColors.divider, height: 20),
          _buildRow('Paid By', Text(expense.effectivePaidBy, style: const TextStyle(fontWeight: FontWeight.w500))),
          const Divider(color: BrandColors.divider, height: 20),
          _buildRow('Payment Method', Text(expense.paymentMethod, style: const TextStyle(fontWeight: FontWeight.w500))),
          const Divider(color: BrandColors.divider, height: 20),
          _buildRow('Date', Text(ExpenseFormatter.formatDateLine1(expense.date), style: const TextStyle(fontWeight: FontWeight.w500))),
          if (expense.quantity != null) ...[
            const Divider(color: BrandColors.divider, height: 20),
            _buildRow('Quantity', Text('${expense.quantity} ${expense.unit ?? ""}', style: const TextStyle(fontWeight: FontWeight.w500))),
          ],
        ],
      ),
    );
  }
}
