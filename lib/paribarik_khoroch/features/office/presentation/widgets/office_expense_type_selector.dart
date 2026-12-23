import 'package:flutter/material.dart';
import '../../data/models/office_expense_type.dart';

class OfficeExpenseTypeSelector extends StatelessWidget {
  final OfficeExpenseType selectedType;
  final ValueChanged<OfficeExpenseType> onTypeChanged;

  const OfficeExpenseTypeSelector({
    super.key,
    required this.selectedType,
    required this.onTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Office Expense Type *',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFD1D5DB)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<OfficeExpenseType>(
              isExpanded: true,
              value: selectedType,
              icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF4B5563)),
              items: OfficeExpenseType.values.map((type) {
                return DropdownMenuItem<OfficeExpenseType>(
                  value: type,
                  child: Row(
                    children: [
                      Icon(
                        type == OfficeExpenseType.reimbursable
                            ? Icons.receipt_long
                            : type == OfficeExpenseType.meal
                                ? Icons.restaurant
                                : Icons.local_cafe,
                        size: 20,
                        color: type == OfficeExpenseType.reimbursable
                            ? const Color(0xFF2563EB)
                            : type == OfficeExpenseType.meal
                                ? const Color(0xFFD97706)
                                : const Color(0xFF059669),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              type.displayName,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1F2937),
                              ),
                            ),
                            Text(
                              type.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  onTypeChanged(val);
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}

