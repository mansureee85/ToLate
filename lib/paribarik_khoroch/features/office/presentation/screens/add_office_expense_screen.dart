import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/validators/financial_validator.dart';
import '../../../../core/widgets/amount_field.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/other_text_field.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/reimbursement_status.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/receivable_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../constants/office_expense_constants.dart';
import '../../data/models/office_expense_type.dart';
import '../../../../shared/models/office_meal_model.dart';
import '../widgets/office_expense_item_selector.dart';
import '../widgets/office_expense_type_selector.dart';
import '../../../expense/services/receipt_image_helper.dart';

part 'add_office_expense_save.dart';
part 'add_office_expense_forms.dart';
part 'add_office_expense_tiles.dart';
class AddOfficeExpenseScreen extends StatefulWidget {
  const AddOfficeExpenseScreen({super.key});

  @override
  State<AddOfficeExpenseScreen> createState() => _AddOfficeExpenseScreenState();
}

class _AddOfficeExpenseScreenState extends State<AddOfficeExpenseScreen> {
  final _formKey = GlobalKey<FormState>();

  // Type selection
  OfficeExpenseType _selectedType = OfficeExpenseType.reimbursable;

  // Type A (Reimbursable) Fields
  DateTime _selectedDate = DateTime.now();
  String _selectedSubcategory = 'Office Purchase';
  final _itemController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _customSubcategoryController = TextEditingController();
  final _customPaidByController = TextEditingController();
  String _selectedEnteredBy = AppConstants.userMansur;
  String _selectedPaidBy = AppConstants.accountMansurPocket;
  String? _receiptPath;

  // Type B (Meal) Fields
  bool _isMealBazarMode = false;
  DateTime _mealMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  final _totalMealsController = TextEditingController();
  final _mealRateController = TextEditingController();
  final _mealPaidController = TextEditingController();
  final _mealBazarItemController = TextEditingController();
  final _mealBazarAmountController = TextEditingController();

  // Type C (Personal) Fields
  final _personalItemController = TextEditingController();
  final _personalAmountController = TextEditingController();

  final List<String> _users = [
    AppConstants.userMansur,
    AppConstants.userSarmin,
  ];

  final List<String> _paymentSources = [
    AppConstants.accountMansurPocket,
    AppConstants.accountPubaliBank,
    AppConstants.accountBkash,
    AppConstants.accountNagad,
    AppConstants.accountRocket,
    'Sarmin',
    AppConstants.cardBrac,
    AppConstants.cardMeghna,
    'Other',
  ];

  @override
  void dispose() {
    _itemController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    _customSubcategoryController.dispose();
    _customPaidByController.dispose();
    _totalMealsController.dispose();
    _mealRateController.dispose();
    _mealPaidController.dispose();
    _mealBazarItemController.dispose();
    _mealBazarAmountController.dispose();
    _personalItemController.dispose();
    _personalAmountController.dispose();
    super.dispose();
  }

  // Meal Auto Calculations
  double get _totalMealCost {
    final meals = double.tryParse(_totalMealsController.text.trim()) ?? 0.0;
    final rate = double.tryParse(_mealRateController.text.trim()) ?? 0.0;
    return meals * rate;
  }

  double get _mealOutstanding {
    final paid = double.tryParse(_mealPaidController.text.trim()) ?? 0.0;
    return max(0.0, _totalMealCost - paid);
  }

  double get _mealAdvance {
    final paid = double.tryParse(_mealPaidController.text.trim()) ?? 0.0;
    return max(0.0, paid - _totalMealCost);
  }

  void _update(VoidCallback fn) => setState(fn);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text('Add Office Expense'),
        backgroundColor: Colors.white,
        foregroundColor: BrandColors.textPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Office Expense Type Selector (FIRST FIELD)
              OfficeExpenseTypeSelector(
                selectedType: _selectedType,
                onTypeChanged: (type) {
                  setState(() => _selectedType = type);
                },
              ),
              const SizedBox(height: 16),

              // 2. Dynamic Form Based on Selected Type
              if (_selectedType == OfficeExpenseType.reimbursable)
                _buildReimbursableForm()
              else if (_selectedType == OfficeExpenseType.meal)
                _buildMealForm()
              else
                _buildPersonalForm(),

              const SizedBox(height: 24),

              // Save Button
              FilledButton.icon(
                onPressed: _saveForm,
                icon: const Icon(Icons.check, color: Colors.white),
                label: Text(
                  'Save ${_selectedType.displayName}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _selectedType == OfficeExpenseType.reimbursable
                      ? const Color(0xFF2563EB)
                      : _selectedType == OfficeExpenseType.meal
                          ? const Color(0xFFD97706)
                          : const Color(0xFF059669),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // Type A: Reimbursable Office Expense
  // -------------------------------------------------------------
}
