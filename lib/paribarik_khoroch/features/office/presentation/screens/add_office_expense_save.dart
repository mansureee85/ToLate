part of 'add_office_expense_screen.dart';

extension _AddOfficeExpenseSave on _AddOfficeExpenseScreenState {
  void _pickReceipt() async {
    final path = await ReceiptImageHelper.pickImageFromGallery();
    if (path != null && mounted) {
      _update(() => _receiptPath = path);
    }
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;

    final finance = context.read<FinanceProvider>();

    String finalPaidBy = _selectedPaidBy;
    if (_selectedPaidBy == 'Other') {
      finalPaidBy = _customPaidByController.text.trim();
      if (finalPaidBy.isNotEmpty) {
        await finance.addCustomOtherValue('paymentSource', finalPaidBy);
      }
    }
    final isCard = finalPaidBy.contains('Credit Card');

    if (_selectedType == OfficeExpenseType.reimbursable) {
      // ---------------------------------------------------------
      // Type A: Reimbursable Office Expense
      // ---------------------------------------------------------
      final amount = double.parse(_amountController.text.trim());
      String finalSubcategory = _selectedSubcategory;
      if (_selectedSubcategory == 'Other') {
        finalSubcategory = _customSubcategoryController.text.trim();
        if (finalSubcategory.isNotEmpty) {
          await finance.addCustomOtherValue('category', finalSubcategory);
        }
      }

      final itemName = _itemController.text.trim().isNotEmpty
          ? _itemController.text.trim()
          : finalSubcategory;

      final transactionId = const Uuid().v4();
      final transaction = TransactionModel(
        id: transactionId,
        type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
        date: _selectedDate,
        amount: amount,
        paidBy: finalPaidBy,
        enteredBy: _selectedEnteredBy,
        forWhom: 'Office',
        category: 'Office',
        subcategory: finalSubcategory,
        item: itemName,
        note: _noteController.text.trim(),
        receiptUrl: _receiptPath,
        isReimbursable: true,
        reimbursementStatus: ReimbursementStatus.pending,
        reimbursedAmount: 0.0,
      );

      // Create Receivable tracking
      final receivable = ReceivableModel(
        id: const Uuid().v4(),
        personName: 'Office',
        originalAmount: amount,
        date: _selectedDate,
        purpose: 'Reimbursable office expense: $itemName',
        isActive: true,
      );

      await finance.addTransaction(transaction);
      await finance.addReceivable(receivable);

    } else if (_selectedType == OfficeExpenseType.meal) {
      // ---------------------------------------------------------
      // Type B: Office Meal (NO Receivable)
      // ---------------------------------------------------------
      if (_isMealBazarMode) {
        // Daily Meal Bazar
        final amount = double.parse(_mealBazarAmountController.text.trim());
        final item = _mealBazarItemController.text.trim().isNotEmpty
            ? _mealBazarItemController.text.trim()
            : 'Meal Bazar';

        final transaction = TransactionModel(
          id: const Uuid().v4(),
          type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
          date: _selectedDate,
          amount: amount,
          paidBy: finalPaidBy,
          enteredBy: _selectedEnteredBy,
          forWhom: 'Office',
          category: 'Office Food',
          subcategory: 'Office Meal Bazar',
          item: item,
          note: _noteController.text.trim(),
          receiptUrl: _receiptPath,
          isReimbursable: false,
        );
        await finance.addTransaction(transaction);
      } else {
        // Monthly Meal Account
        final meals = double.parse(_totalMealsController.text.trim());
        final rate = double.parse(_mealRateController.text.trim());
        final paid = double.tryParse(_mealPaidController.text.trim()) ?? 0.0;
        final monthKey = DateFormatter.getMonthKey(_mealMonth);

        final mealRecord = OfficeMealModel(
          id: const Uuid().v4(),
          monthKey: monthKey,
          totalMeals: meals.toInt(),
          mealRate: rate,
          amountPaid: paid,
          notes: _noteController.text.trim(),
        );

        await finance.saveOfficeMealRecord(mealRecord);

        if (paid > 0) {
          final transaction = TransactionModel(
            id: const Uuid().v4(),
            type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
            date: _selectedDate,
            amount: paid,
            paidBy: finalPaidBy,
            enteredBy: _selectedEnteredBy,
            forWhom: 'Office',
            category: 'Office Food',
            subcategory: 'Office Meal Payment',
            item: 'Office Meal Bill ($monthKey)',
            note: _noteController.text.trim(),
            receiptUrl: _receiptPath,
            isReimbursable: false,
          );
          await finance.addTransaction(transaction);
        }
      }

    } else if (_selectedType == OfficeExpenseType.personal) {
      // ---------------------------------------------------------
      // Type C: Office-related Personal (NO Receivable)
      // ---------------------------------------------------------
      final amount = double.parse(_personalAmountController.text.trim());
      final item = _personalItemController.text.trim().isNotEmpty
          ? _personalItemController.text.trim()
          : 'Office Snacks';

      final transaction = TransactionModel(
        id: const Uuid().v4(),
        type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
        date: _selectedDate,
        amount: amount,
        paidBy: finalPaidBy,
        enteredBy: _selectedEnteredBy,
        forWhom: 'Office',
        category: 'Office Food',
        subcategory: 'Office Personal',
        item: item,
        note: _noteController.text.trim(),
        receiptUrl: _receiptPath,
        isReimbursable: false,
      );
      await finance.addTransaction(transaction);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_selectedType.displayName} saved successfully')),
      );
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    }
  }

}
