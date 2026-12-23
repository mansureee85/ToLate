import 'package:flutter/material.dart';
import '../../../../app/constants/app_constants.dart';

class PaidBySelector extends StatelessWidget {
  final String selectedPaidBy;
  final ValueChanged<String> onSelected;

  static const List<String> standardOptions = [
    'Mansur Pocket',
    'Pubali Bank',
    'Sarmin',
    'BRAC Credit Card',
    'Meghna Credit Card',
    'Other',
  ];

  const PaidBySelector({
    super.key,
    required this.selectedPaidBy,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final options = AppConstants.isSarminLockedBuild
        ? <String>[AppConstants.accountSarminMoney]
        : standardOptions;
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

