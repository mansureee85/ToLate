import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/validators/financial_validator.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/amount_field.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/office_meal_model.dart';

class AddMealRecordScreen extends StatefulWidget {
  const AddMealRecordScreen({super.key});

  @override
  State<AddMealRecordScreen> createState() => _AddMealRecordScreenState();
}

class _AddMealRecordScreenState extends State<AddMealRecordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mealsController = TextEditingController();
  final _rateController = TextEditingController();
  final _paidController = TextEditingController();
  final _notesController = TextEditingController();

  double _calculatedCost = 0.0;

  @override
  void dispose() {
    _mealsController.dispose();
    _rateController.dispose();
    _paidController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _calculateCost() {
    final meals = int.tryParse(_mealsController.text.trim()) ?? 0;
    final rate = double.tryParse(_rateController.text.trim()) ?? 0.0;
    setState(() {
      _calculatedCost = meals * rate;
    });
  }

  void _saveMeal() async {
    if (!_formKey.currentState!.validate()) return;

    final finance = context.read<FinanceProvider>();
    final meals = int.parse(_mealsController.text.trim());
    final rate = double.parse(_rateController.text.trim());
    final paid = double.tryParse(_paidController.text.trim()) ?? 0.0;

    final meal = OfficeMealModel(
      id: 'meal_${finance.currentMonthKey}',
      monthKey: finance.currentMonthKey,
      totalMeals: meals,
      mealRate: rate,
      amountPaid: paid,
      notes: _notesController.text.trim(),
    );

    await finance.saveOfficeMealRecord(meal);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();

    return Scaffold(
      appBar: AppBar(title: Text('Office Meals: ${finance.currentMonthKey}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomTextField(
                controller: _mealsController,
                label: 'Total Meals (e.g. 22)',
                keyboardType: TextInputType.number,
                prefixIcon: Icons.restaurant,
                onChanged: (_) => _calculateCost(),
                validator: (v) => (int.tryParse(v ?? '') == null || int.parse(v!) < 0) ? 'Enter valid meals count' : null,
              ),
              const SizedBox(height: 16),
              AmountField(
                controller: _rateController,
                label: 'Meal Rate (৳ per meal, e.g. 60)',
                onChanged: (_) => _calculateCost(),
                validator: FinancialValidator.validateAmount,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Meal Cost (Meals × Rate):', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                      '৳$_calculatedCost',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.orange.shade900),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _paidController,
                label: 'Amount Paid (৳)',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                prefixIcon: Icons.payment,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _notesController,
                label: 'Notes (Optional)',
                prefixIcon: Icons.notes,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saveMeal,
                icon: const Icon(Icons.check),
                label: const Text('Save Meal Record', style: TextStyle(fontSize: 16)),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.orange.shade800,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
