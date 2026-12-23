import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../shared/controllers/finance_provider.dart';

class PaidBySelector extends StatelessWidget {
  final String selectedPaidBy;
  final ValueChanged<String> onSelected;

  static const List<String> standardOptions = [
    AppConstants.accountMansurPocket,
    AppConstants.accountPubaliBank,
    AppConstants.accountSarminMoney,
    'Other',
  ];

  const PaidBySelector({
    super.key,
    required this.selectedPaidBy,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final options = AppConstants.isSarminLockedBuild
        ? <String>[AppConstants.accountSarminMoney]
        : finance.getActivePaymentOptions(includeCards: true, includeOther: true);
    final safeVal = options.contains(selectedPaidBy) ? selectedPaidBy : options.first;
    return DropdownButtonFormField<String>(
      initialValue: safeVal,
      decoration: InputDecoration(
        labelText: 'Paid By / কার পকেট বা অ্যাকাউন্ট থেকে *',
        prefixIcon: const Icon(Icons.account_balance_wallet, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      items: options.map((opt) {
        return DropdownMenuItem<String>(
          value: opt,
          child: Text(opt),
        );
      }).toList(),
      onChanged: (val) {
        if (val != null) onSelected(val);
      },
    );
  }
}

