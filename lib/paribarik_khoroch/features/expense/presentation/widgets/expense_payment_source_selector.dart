import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/widgets/other_text_field.dart';
import '../../../../shared/controllers/finance_provider.dart';

class ExpensePaymentSourceSelector extends StatelessWidget {
  final String selectedSource;
  final ValueChanged<String> onSelected;
  final TextEditingController customController;

  static const List<String> standardSources = [
    AppConstants.accountMansurPocket,
    AppConstants.accountPubaliBank,
    AppConstants.accountSarminMoney,
    'Other',
  ];

  const ExpensePaymentSourceSelector({
    super.key,
    required this.selectedSource,
    required this.onSelected,
    required this.customController,
  });

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final sources = finance.getActivePaymentOptions(
      includeCards: true,
      includeOther: true,
    );
    final safeValue = sources.contains(selectedSource) ? selectedSource : 'Other';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: safeValue,
          decoration: const InputDecoration(labelText: 'Paid By / Payment Source'),
          items: sources
              .map((src) => DropdownMenuItem(value: src, child: Text(src)))
              .toList(),
          onChanged: (val) {
            if (val != null) onSelected(val);
          },
        ),
        if (selectedSource == 'Other') ...[
          const SizedBox(height: 8),
          OtherTextField(
            controller: customController,
            label: 'Custom Payment Source',
            hint: 'e.g. Nagad, Friend cash',
          ),
        ],
      ],
    );
  }
}

