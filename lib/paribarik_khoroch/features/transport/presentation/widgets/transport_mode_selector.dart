import 'package:flutter/material.dart';
import '../../../../shared/enums/transport_mode.dart';
import '../../../../core/widgets/other_text_field.dart';

class TransportModeSelector extends StatelessWidget {
  final String selectedMode;
  final TextEditingController customModeController;
  final ValueChanged<String?> onChanged;

  const TransportModeSelector({
    super.key,
    required this.selectedMode,
    required this.customModeController,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: selectedMode,
          decoration: const InputDecoration(labelText: 'Transport Mode'),
          items: TransportMode.values
              .map((m) => DropdownMenuItem(value: m.name, child: Text(m.displayName)))
              .toList(),
          onChanged: onChanged,
        ),
        if (selectedMode == 'other') ...[
          const SizedBox(height: 8),
          OtherTextField(
            controller: customModeController,
            label: 'Custom Transport Mode',
            hint: 'e.g. Scooter, Boat',
          ),
        ],
      ],
    );
  }
}

