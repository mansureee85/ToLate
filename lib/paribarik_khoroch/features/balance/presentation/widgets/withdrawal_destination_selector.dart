import 'package:flutter/material.dart';
import '../../../../core/widgets/custom_text_field.dart';

class WithdrawalDestinationSelector extends StatelessWidget {
  final String destination;
  final ValueChanged<String> onChanged;
  final TextEditingController pocketAmountController;
  final TextEditingController sarminAmountController;

  const WithdrawalDestinationSelector({
    super.key,
    required this.destination,
    required this.onChanged,
    required this.pocketAmountController,
    required this.sarminAmountController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Where did the money go? (Section 8):',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        RadioListTile<String>(
          contentPadding: EdgeInsets.zero,
          title: const Text('Mansur Pocket'),
          value: 'Mansur Pocket',
          groupValue: destination,
          onChanged: (val) {
            if (val != null) onChanged(val);
          },
        ),
        RadioListTile<String>(
          contentPadding: EdgeInsets.zero,
          title: const Text("Sarmin's Money"),
          value: 'Sarmin',
          groupValue: destination,
          onChanged: (val) {
            if (val != null) onChanged(val);
          },
        ),
        RadioListTile<String>(
          contentPadding: EdgeInsets.zero,
          title: const Text('Split between Pocket & Sarmin'),
          value: 'Split',
          groupValue: destination,
          onChanged: (val) {
            if (val != null) onChanged(val);
          },
        ),
        if (destination == 'Split') ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: CustomTextField(
                  controller: pocketAmountController,
                  label: 'Mansur Pocket (৳)',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CustomTextField(
                  controller: sarminAmountController,
                  label: 'Sarmin (৳)',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

