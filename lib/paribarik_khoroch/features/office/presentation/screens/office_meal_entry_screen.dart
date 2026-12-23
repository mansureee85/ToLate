import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/office_meal_model.dart' as shared_meal;
import '../../data/models/office_meal_model.dart';

class OfficeMealEntryScreen extends StatefulWidget {
  final OfficeMealModel? initialMeal;

  const OfficeMealEntryScreen({super.key, this.initialMeal});

  @override
  State<OfficeMealEntryScreen> createState() => _OfficeMealEntryScreenState();
}

class _OfficeMealEntryScreenState extends State<OfficeMealEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _totalMealsController;
  late TextEditingController _mealRateController;
  late TextEditingController _khalaBillController;
  late TextEditingController _amountPaidController;
  late TextEditingController _noteController;
  String _selectedPaidBy = AppConstants.accountMansurPocket;

  @override
  void initState() {
    super.initState();
    final meal = widget.initialMeal;
    _totalMealsController = TextEditingController(
      text: (meal != null && meal.totalMeals > 0)
          ? (meal.totalMeals % 1 == 0 ? meal.totalMeals.toInt().toString() : meal.totalMeals.toString())
          : '',
    );
    _mealRateController = TextEditingController(
      text: (meal != null && meal.mealRate > 0)
          ? (meal.mealRate % 1 == 0 ? meal.mealRate.toInt().toString() : meal.mealRate.toString())
          : '',
    );
    _khalaBillController = TextEditingController(
      text: (meal != null ? meal.khalaBill : 500.0).toStringAsFixed(0),
    );
    _amountPaidController = TextEditingController(
      text: (meal != null && meal.amountPaid > 0)
          ? (meal.amountPaid % 1 == 0 ? meal.amountPaid.toInt().toString() : meal.amountPaid.toString())
          : '',
    );
    _noteController = TextEditingController(text: meal?.note ?? '');
    _selectedPaidBy = (meal != null && meal.paidBy.isNotEmpty) ? meal.paidBy : AppConstants.accountMansurPocket;
  }

  @override
  void dispose() {
    _totalMealsController.dispose();
    _mealRateController.dispose();
    _khalaBillController.dispose();
    _amountPaidController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double get _totalCost {
    final m = double.tryParse(_totalMealsController.text.trim()) ?? 0.0;
    final r = double.tryParse(_mealRateController.text.trim()) ?? 0.0;
    final k = double.tryParse(_khalaBillController.text.trim()) ?? 0.0;
    return (m * r) + k;
  }

  double get _outstanding {
    final cost = _totalCost;
    final paid = double.tryParse(_amountPaidController.text.trim()) ?? 0.0;
    return paid < cost ? cost - paid : 0.0;
  }

  double get _advance {
    final cost = _totalCost;
    final paid = double.tryParse(_amountPaidController.text.trim()) ?? 0.0;
    return paid > cost ? paid - cost : 0.0;
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    final finance = context.read<FinanceProvider>();
    final meals = double.parse(_totalMealsController.text.trim());
    final rate = double.parse(_mealRateController.text.trim());
    final khala = double.tryParse(_khalaBillController.text.trim()) ?? 0.0;
    final paid = double.tryParse(_amountPaidController.text.trim()) ?? 0.0;
    final month = widget.initialMeal?.month ?? DateFormatter.getMonthKey(finance.selectedDate);

    final updated = OfficeMealModel(
      id: widget.initialMeal?.id ?? 'meal_${DateTime.now().millisecondsSinceEpoch}',
      month: month,
      totalMeals: meals,
      mealRate: rate,
      khalaBill: khala,
      amountPaid: paid,
      paidBy: _selectedPaidBy,
      note: _noteController.text.trim(),
      enteredBy: finance.settings.activeUser,
    );

    await finance.saveOfficeMealRecord(
      shared_meal.OfficeMealModel(
        id: updated.id,
        monthKey: month,
        totalMeals: meals.toInt(),
        mealRate: rate,
        khalaBill: khala,
        amountPaid: paid,
        notes: _noteController.text.trim(),
      ),
    );

    if (mounted) {
      Navigator.pop(context, updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: Text(widget.initialMeal != null ? 'Edit Office Meal Record' : 'Add Office Meal Record'),
        backgroundColor: Colors.white,
        foregroundColor: BrandColors.textPrimary,
        titleTextStyle: const TextStyle(color: BrandColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w600),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _totalMealsController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Total Meals',
                  hintText: 'e.g., 25',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) => (v == null || double.tryParse(v) == null) ? 'Enter meals count' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _mealRateController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Meal Rate',
                  prefixText: '৳ ',
                  hintText: 'e.g., 80',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) => (v == null || double.tryParse(v) == null) ? 'Enter meal rate' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _khalaBillController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'খালার বিল / বুয়া বিল (Khala Bill)',
                  prefixText: '৳ ',
                  hintText: 'মাসিক 500',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: BrandColors.divider),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Meal Cost (auto):', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                      '৳${_totalCost.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: BrandColors.primary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amountPaidController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount Paid',
                  prefixText: '৳ ',
                  hintText: 'e.g., 2000 (0 if unpaid)',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  if (v != null && v.isNotEmpty && double.tryParse(v) == null) {
                    return 'Enter valid paid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: BrandColors.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Outstanding:', style: TextStyle(fontSize: 11, color: BrandColors.textSecondary)),
                          Text('৳${_outstanding.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: BrandColors.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Advance:', style: TextStyle(fontSize: 11, color: BrandColors.textSecondary)),
                          Text('৳${_advance.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _selectedPaidBy,
                decoration: const InputDecoration(
                  labelText: 'Payment Source',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: const [
                  DropdownMenuItem(value: AppConstants.accountMansurPocket, child: Text(AppConstants.accountMansurPocket)),
                  DropdownMenuItem(value: AppConstants.accountPubaliBank, child: Text(AppConstants.accountPubaliBank)),
                  DropdownMenuItem(value: 'Other', child: Text('Other')),
                ],
                onChanged: (val) => setState(() => _selectedPaidBy = val ?? AppConstants.accountMansurPocket),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (Optional)',
                  hintText: 'e.g., Paid to meal manager',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: BrandColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Save Meal Record', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

