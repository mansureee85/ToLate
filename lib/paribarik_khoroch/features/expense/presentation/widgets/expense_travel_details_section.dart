import 'package:flutter/material.dart';
import '../../../../shared/enums/transport_mode.dart';
import '../../../../core/widgets/other_text_field.dart';
import '../../../../core/validators/financial_validator.dart';
import '../../../transport/presentation/widgets/location_autocomplete_field.dart';

class ExpenseTravelDetailsSection extends StatelessWidget {
  final TextEditingController fromController;
  final TextEditingController toController;
  final String selectedMode;
  final TextEditingController customModeController;
  final ValueChanged<String?> onModeChanged;
  final TextEditingController fareController;
  final List<String> locationSuggestions;

  const ExpenseTravelDetailsSection({
    super.key,
    required this.fromController,
    required this.toController,
    required this.selectedMode,
    required this.customModeController,
    required this.onModeChanged,
    required this.fareController,
    this.locationSuggestions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blueGrey.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blueGrey.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.directions_transit, size: 18, color: Colors.blueGrey),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Travel / Transport Details (যাতায়াত ও বাহনের বিবরণ)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.blueGrey),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LocationAutocompleteField(
            controller: fromController,
            label: 'From (কোথা থেকে)',
            prefixIcon: Icons.my_location,
            suggestions: locationSuggestions,
            validator: (v) => FinancialValidator.validateRequired(v, 'From location'),
          ),
          const SizedBox(height: 12),
          LocationAutocompleteField(
            controller: toController,
            label: 'To (কোথায়)',
            prefixIcon: Icons.location_on,
            suggestions: locationSuggestions,
            validator: (v) => FinancialValidator.validateRequired(v, 'To location'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: selectedMode,
            decoration: const InputDecoration(
              labelText: 'Vehicle / কিসে যাচ্ছেন',
              prefixIcon: Icon(Icons.commute, size: 20),
            ),
            items: TransportMode.values
                .map((m) => DropdownMenuItem(value: m.name, child: Text(m.displayName)))
                .toList(),
            onChanged: onModeChanged,
          ),
          if (selectedMode == 'other') ...[
            const SizedBox(height: 8),
            OtherTextField(
              controller: customModeController,
              label: 'Custom Vehicle (অন্যান্য বাহন)',
              hint: 'e.g. Scooter, Boat, Air',
            ),
          ],
        ],
      ),
    );
  }
}
