import 'expense_amount_validator.dart';
import 'expense_date_validator.dart';
import 'expense_quantity_validator.dart';

class ExpenseValidator {
  static String? validateDate(DateTime? date) => ExpenseDateValidator.validate(date);
  static String? validateAmount(String? val) => ExpenseAmountValidator.validate(val);
  static String? validateQuantity(String? val) => ExpenseQuantityValidator.validateQuantity(val);
  static String? validateUnit(String? unit, String? qty) =>
      ExpenseQuantityValidator.validateUnit(unit, qty);

  static String? validateRequired(String? val, String fieldName) {
    if (val == null || val.trim().isEmpty) {
      return '$fieldName is required / $fieldName আবশ্যক';
    }
    return null;
  }

  static String? validateCustomOther(String? baseSelection, String? customVal, String fieldName) {
    if (baseSelection == 'Other') {
      if (customVal == null || customVal.trim().isEmpty) {
        return 'Please specify custom $fieldName / নির্দিষ্ট নাম লিখুন';
      }
    }
    return null;
  }

  static String? validate(dynamic model) {
    if (model.amount <= 0) return 'Amount must be greater than 0';
    if (model.effectiveForWhom.isEmpty) return 'For Whom is required';
    if (model.effectiveCategory.isEmpty) return 'Category is required';
    if (model.effectiveItem.isEmpty) return 'Item name is required';
    if (model.effectivePaidBy.isEmpty) return 'Paid By is required';
    if (model.effectivePaymentMethod.isEmpty) return 'Payment Method is required';
    return null;
  }
}
