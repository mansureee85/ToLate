import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';
import '../../domain/usecases/create_expense_usecase.dart';
import '../../domain/usecases/update_expense_usecase.dart';
import '../../domain/validators/expense_validator.dart';
import 'package:tolate/paribarik_khoroch/features/office/data/models/office_expense_type.dart';

class ExpenseFormController extends ChangeNotifier {
  final CreateExpenseUseCase? createUseCase;
  final UpdateExpenseUseCase? updateUseCase;
  final ExpenseRepository repository;

  DateTime selectedDate = DateTime.now();
  String selectedForWhom = 'Family';
  final TextEditingController customForWhomController = TextEditingController();

  OfficeExpenseType? officeExpenseType;

  String selectedCategory = 'Grocery';
  final TextEditingController customCategoryController = TextEditingController();

  final TextEditingController itemController = TextEditingController();
  final TextEditingController customItemController = TextEditingController();

  final TextEditingController quantityController = TextEditingController();
  String selectedUnit = 'kg';
  final TextEditingController customUnitController = TextEditingController();
  final TextEditingController unitPriceController = TextEditingController();

  final TextEditingController amountController = TextEditingController();

  String selectedPaidBy = 'Mansur Pocket';
  final TextEditingController customPaidByController = TextEditingController();

  String selectedPaymentMethod = 'Cash';
  final TextEditingController customPaymentMethodController = TextEditingController();

  final TextEditingController noteController = TextEditingController();
  String? receiptUrl;
  String? receiptThumbnail;

  bool isMonthlyMegaBazar = false;
  bool isReimbursable = false;
  String? existingId;
  bool isEditMode = false;
  bool isSaving = false;
  String? errorMessage;
  ExpenseModel? lastSavedExpense;

  ExpenseFormController({
    this.createUseCase,
    this.updateUseCase,
    required this.repository,
  });

  void initForCreate() {
    isEditMode = false;
    existingId = null;
    selectedDate = DateTime.now();
    selectedForWhom = 'Family';
    selectedCategory = 'Grocery';
    selectedUnit = 'kg';
    selectedPaidBy = AppConstants.isSarminLockedBuild
        ? AppConstants.accountSarminMoney
        : 'Mansur Pocket';
    selectedPaymentMethod = 'Cash';
    isMonthlyMegaBazar = false;
    clearControllers();
  }

  void initForEdit(ExpenseModel exp) {
    isEditMode = true;
    existingId = exp.id;
    selectedDate = exp.date;

    selectedForWhom = exp.forWhom;
    customForWhomController.text = exp.forWhomCustom ?? '';

    selectedCategory = exp.category;
    customCategoryController.text = exp.categoryCustom ?? '';

    isMonthlyMegaBazar = exp.subCategory == 'Monthly Mega Bazar' ||
        (exp.note?.contains('মাসিক বড় বাজার') ?? false) ||
        (exp.note?.contains('Mega Bazar') ?? false);

    itemController.text = exp.item;
    customItemController.text = exp.itemCustom ?? '';

    quantityController.text = exp.quantity != null ? exp.quantity.toString() : '';
    selectedUnit = exp.unit ?? 'kg';
    customUnitController.text = exp.unitCustom ?? '';
    unitPriceController.text = exp.unitPrice != null ? exp.unitPrice.toString() : '';

    amountController.text = exp.amount == exp.amount.roundToDouble()
        ? exp.amount.toStringAsFixed(0)
        : exp.amount.toString();

    selectedPaidBy = exp.paidBy;
    customPaidByController.text = exp.paidByCustom ?? '';

    selectedPaymentMethod = exp.paymentMethod;
    customPaymentMethodController.text = exp.paymentMethodCustom ?? '';

    noteController.text = exp.note ?? '';
    receiptUrl = exp.receiptUrl;
    receiptThumbnail = exp.receiptThumbnail;
    isReimbursable = exp.isReimbursable;
    notifyListeners();
  }

  void calculateAmount() {
    final qty = double.tryParse(quantityController.text.trim());
    final price = double.tryParse(unitPriceController.text.trim());
    if (qty != null && price != null && qty > 0 && price > 0) {
      amountController.text = (qty * price).toStringAsFixed(2);
      notifyListeners();
    }
  }

  void setDate(DateTime date) {
    selectedDate = date;
    notifyListeners();
  }

  void setForWhom(String val) {
    selectedForWhom = val;
    if (val != 'Office') {
      officeExpenseType = null;
    }
    notifyListeners();
  }

  void setOfficeExpenseType(OfficeExpenseType type) {
    officeExpenseType = type;
    if (type == OfficeExpenseType.reimbursable) {
      isReimbursable = true;
      selectedCategory = 'Office Purchase';
    } else if (type == OfficeExpenseType.meal) {
      isReimbursable = false;
      selectedCategory = 'Office Meal';
    } else if (type == OfficeExpenseType.personal) {
      isReimbursable = false;
      selectedCategory = 'Office Personal';
    }
    notifyListeners();
  }

  void setCategory(String val) {
    if (selectedCategory != val) {
      itemController.clear();
      customItemController.clear();
    }
    selectedCategory = val;
    final lower = val.trim().toLowerCase();
    const bazar = {'grocery', 'vegetables', 'fruits', 'fish', 'meat', 'rice', 'oil', 'onion', 'office meal'};
    if (!bazar.contains(lower)) {
      isMonthlyMegaBazar = false;
      quantityController.clear();
      unitPriceController.clear();
    }
    notifyListeners();
  }

  void setUnit(String val) {
    selectedUnit = val;
    notifyListeners();
  }

  void setPaidBy(String val) {
    selectedPaidBy = val;
    final lower = val.toLowerCase();
    if (lower.contains('card')) {
      selectedPaymentMethod = 'Card';
    } else if (lower.contains('bank')) {
      selectedPaymentMethod = 'Bank';
    } else if (lower.contains('bkash') || lower.contains('nagad') || lower.contains('rocket')) {
      selectedPaymentMethod = 'Mobile Banking';
    } else if (lower.contains('pocket') || lower.contains('cash') || lower.contains('sarmin') || lower.contains('sharmin')) {
      selectedPaymentMethod = 'Cash';
    }
    notifyListeners();
  }

  void setPaymentMethod(String val) {
    selectedPaymentMethod = val;
    notifyListeners();
  }

  void setReceipt(String? path) {
    receiptUrl = path;
    notifyListeners();
  }

  void setIsMonthlyMegaBazar(bool val) {
    isMonthlyMegaBazar = val;
    notifyListeners();
  }

  ExpenseModel buildExpenseModel() {
    final qty = double.tryParse(quantityController.text.trim());
    final price = double.tryParse(unitPriceController.text.trim());
    final amt = double.tryParse(amountController.text.trim()) ?? 0.0;

    final subCat = isMonthlyMegaBazar
        ? 'Monthly Mega Bazar'
        : officeExpenseType?.name;

    return ExpenseModel(
      id: existingId ?? const Uuid().v4(),
      date: selectedDate,
      forWhom: selectedForWhom,
      forWhomCustom: selectedForWhom == 'Other' ? customForWhomController.text.trim() : null,
      category: selectedCategory,
      categoryCustom: selectedCategory == 'Other' ? customCategoryController.text.trim() : null,
      subCategory: subCat,
      item: itemController.text.trim(),
      itemCustom: itemController.text.trim() == 'Other' ? customItemController.text.trim() : null,
      quantity: qty,
      unit: qty != null ? selectedUnit : null,
      unitCustom: selectedUnit == 'Other' ? customUnitController.text.trim() : null,
      unitPrice: price,
      amount: amt,
      paidBy: selectedPaidBy,
      paidByCustom: selectedPaidBy == 'Other' ? customPaidByController.text.trim() : null,
      paymentMethod: selectedPaymentMethod,
      paymentMethodCustom: selectedPaymentMethod == 'Other' ? customPaymentMethodController.text.trim() : null,
      note: noteController.text.trim().isNotEmpty ? noteController.text.trim() : null,
      receiptUrl: receiptUrl,
      receiptThumbnail: receiptThumbnail,
      enteredBy: 'Mansur Rahman',
      createdAt: DateTime.now(),
      updatedAt: isEditMode ? DateTime.now() : null,
      isReimbursable: selectedForWhom == 'Office'
          ? (officeExpenseType == OfficeExpenseType.reimbursable)
          : isReimbursable,
    );
  }

  Future<bool> save() async {
    final model = buildExpenseModel();
    final validationError = ExpenseValidator.validate(model);
    if (validationError != null) {
      errorMessage = validationError;
      notifyListeners();
      return false;
    }

    isSaving = true;
    errorMessage = null;
    notifyListeners();

    try {
      if (isEditMode) {
        if (updateUseCase != null) {
          await updateUseCase!.execute(model);
        } else {
          await repository.updateExpense(model);
        }
      } else {
        if (createUseCase != null) {
          await createUseCase!.execute(model);
        } else {
          await repository.createExpense(model);
        }
      }

      // Save custom values and recent items
      if (model.effectiveItem.isNotEmpty) {
        await repository.recordRecentItem(model.effectiveItem);
      }
      if (model.effectiveForWhom.isNotEmpty) {
        await repository.recordRecentPerson(model.effectiveForWhom);
      }
      if (model.effectiveCategory.isNotEmpty) {
        await repository.recordRecentCategory(model.effectiveCategory);
      }

      lastSavedExpense = model;
      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  void clearControllers() {
    customForWhomController.clear();
    customCategoryController.clear();
    itemController.clear();
    customItemController.clear();
    quantityController.clear();
    customUnitController.clear();
    unitPriceController.clear();
    amountController.clear();
    customPaidByController.clear();
    customPaymentMethodController.clear();
    noteController.clear();
    receiptUrl = null;
    receiptThumbnail = null;
  }

  @override
  void dispose() {
    customForWhomController.dispose();
    customCategoryController.dispose();
    itemController.dispose();
    customItemController.dispose();
    quantityController.dispose();
    customUnitController.dispose();
    unitPriceController.dispose();
    amountController.dispose();
    customPaidByController.dispose();
    customPaymentMethodController.dispose();
    noteController.dispose();
    super.dispose();
  }
}
