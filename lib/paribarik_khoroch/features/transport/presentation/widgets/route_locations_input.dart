import 'package:flutter/material.dart';
import '../../../../core/validators/financial_validator.dart';
import '../../../../core/widgets/custom_text_field.dart';

class RouteLocationsInput extends StatelessWidget {
  final TextEditingController fromController;
  final TextEditingController toController;

  const RouteLocationsInput({
    super.key,
    required this.fromController,
    required this.toController,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: CustomTextField(
            controller: fromController,
            label: 'From (Origin)',
            prefixIcon: Icons.my_location,
            validator: (v) => FinancialValidator.validateRequired(v, 'From location'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: CustomTextField(
            controller: toController,
            label: 'To (Destination)',
            prefixIcon: Icons.location_on,
            validator: (v) => FinancialValidator.validateRequired(v, 'To location'),
          ),
        ),
      ],
    );
  }
}

