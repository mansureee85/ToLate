part of 'add_office_expense_screen.dart';

extension _AddOfficeExpenseForms on _AddOfficeExpenseScreenState {
  Widget _buildReimbursableForm() {
    final reimbursableCategories = OfficeExpenseConstants.reimbursableCategories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Date
        _buildDatePickerTile(),
        const Divider(),
        const SizedBox(height: 12),

        // Office Category
        DropdownButtonFormField<String>(
          initialValue: reimbursableCategories.contains(_selectedSubcategory)
              ? _selectedSubcategory
              : reimbursableCategories.first,
          decoration: const InputDecoration(labelText: 'Office Category *'),
          items: reimbursableCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (val) {
            if (val != null) {
              _update(() => _selectedSubcategory = val);
            }
          },
        ),
        if (_selectedSubcategory == 'Other') ...[
          const SizedBox(height: 8),
          OtherTextField(
            controller: _customSubcategoryController,
            label: 'Custom Category',
            hint: 'e.g. Courier, Legal Fee',
          ),
        ],
        const SizedBox(height: 16),

        // Item / Expense Name with quick suggestions
        OfficeExpenseItemSelector(
          subcategory: _selectedSubcategory,
          itemController: _itemController,
          onSelectionChanged: () => _update(() {}),
        ),
        const SizedBox(height: 16),

        // Amount with ৳ symbol
        AmountField(
          controller: _amountController,
          label: 'Amount (৳) *',
          validator: FinancialValidator.validateAmount,
        ),
        const SizedBox(height: 16),

        // Entered By
        DropdownButtonFormField<String>(
          initialValue: _selectedEnteredBy,
          decoration: const InputDecoration(labelText: 'Entered By'),
          items: _users.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
          onChanged: (val) => _update(() => _selectedEnteredBy = val ?? AppConstants.userMansur),
        ),
        const SizedBox(height: 16),

        // Paid By
        _buildPaidByDropdown(),
        const SizedBox(height: 16),

        // Reimbursable toggle: Locked ON per spec
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Row(
            children: [
              const Icon(Icons.lock, size: 18, color: Color(0xFF2563EB)),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reimbursable by Office (Locked ON)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E40AF)),
                    ),
                    Text(
                      'Creates pending receivable. Office will owe this money.',
                      style: TextStyle(fontSize: 11, color: Color(0xFF3B82F6)),
                    ),
                  ],
                ),
              ),
              Switch(
                value: true,
                onChanged: null, // Disabled per spec
                activeThumbColor: const Color(0xFF2563EB),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Receipt Upload
        _buildReceiptPickerTile(),
        const SizedBox(height: 16),

        // Note
        CustomTextField(
          controller: _noteController,
          label: 'Note (Optional)',
          prefixIcon: Icons.notes,
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // Type B: Office Meal System
  // -------------------------------------------------------------
  Widget _buildMealForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Mode Switcher: Monthly Account vs Meal Bazar
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                label: const Center(child: Text('Monthly Meal Account')),
                selected: !_isMealBazarMode,
                onSelected: (val) => _update(() => _isMealBazarMode = !val),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ChoiceChip(
                label: const Center(child: Text('Meal Bazar Entry')),
                selected: _isMealBazarMode,
                onSelected: (val) => _update(() => _isMealBazarMode = val),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (!_isMealBazarMode) ...[
          // Month Selector
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Meal Month', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            subtitle: Text(
              DateFormatter.getMonthKey(_mealMonth),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            trailing: const Icon(Icons.calendar_month, color: Color(0xFFD97706)),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _mealMonth,
                firstDate: DateTime(2022),
                lastDate: DateTime(2035),
              );
              if (picked != null) {
                _update(() => _mealMonth = DateTime(picked.year, picked.month, 1));
              }
            },
          ),
          const Divider(),
          const SizedBox(height: 12),

          // Total Meals & Meal Rate
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _totalMealsController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Total Meals *',
                    hintText: 'e.g. 40',
                    prefixIcon: Icon(Icons.restaurant, size: 20),
                  ),
                  onChanged: (_) => _update(() {}),
                  validator: (val) => (val == null || val.trim().isEmpty) ? 'Enter meals' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AmountField(
                  controller: _mealRateController,
                  label: 'Meal Rate (৳) *',
                  hint: 'e.g. 70',
                  onChanged: (_) => _update(() {}),
                  validator: FinancialValidator.validateAmount,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Total Cost (Auto)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Cost (Auto):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                Text(
                  '৳${_totalMealCost.toStringAsFixed(1)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFFB45309)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Amount Paid
          AmountField(
            controller: _mealPaidController,
            label: 'Amount Paid (৳)',
            hint: '0.00',
            onChanged: (_) => _update(() {}),
          ),
          const SizedBox(height: 12),

          // Outstanding / Advance Cards (Auto)
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _mealOutstanding > 0 ? const Color(0xFFFEE2E2) : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Outstanding (বকেয়া)', style: TextStyle(fontSize: 11, color: Color(0xFF4B5563))),
                      const SizedBox(height: 4),
                      Text(
                        '৳${_mealOutstanding.toStringAsFixed(1)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _mealOutstanding > 0 ? const Color(0xFFDC2626) : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _mealAdvance > 0 ? const Color(0xFFD1FAE5) : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Advance (অগ্রিম)', style: TextStyle(fontSize: 11, color: Color(0xFF4B5563))),
                      const SizedBox(height: 4),
                      Text(
                        '৳${_mealAdvance.toStringAsFixed(1)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _mealAdvance > 0 ? const Color(0xFF059669) : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ] else ...[
          // Meal Bazar Entry
          _buildDatePickerTile(),
          const Divider(),
          const SizedBox(height: 12),
          CustomTextField(
            controller: _mealBazarItemController,
            label: 'Bazar Item / বিবরণ *',
            hint: 'e.g. Rice, Fish, Oil, Chicken',
            prefixIcon: Icons.shopping_basket,
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter bazar item' : null,
          ),
          const SizedBox(height: 12),
          AmountField(
            controller: _mealBazarAmountController,
            label: 'Bazar Cost / খরচ (৳) *',
            validator: FinancialValidator.validateAmount,
          ),
        ],

        const SizedBox(height: 16),
        _buildPaidByDropdown(),
        const SizedBox(height: 16),
        _buildNoReceivableNotice(),
        const SizedBox(height: 16),
        CustomTextField(
          controller: _noteController,
          label: 'Note (Optional)',
          prefixIcon: Icons.notes,
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // Type C: Office-related Personal (Biscuits, Tea, Snacks)
  // -------------------------------------------------------------
  Widget _buildPersonalForm() {
    final quickItems = ['Tea', 'Coffee', 'Biscuits', 'Snacks', 'Water / Drink'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDatePickerTile(),
        const Divider(),
        const SizedBox(height: 12),

        // Quick item chips
        const Text(
          'Personal Item / খরচ নির্বাচন করুন *',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF374151)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: quickItems.map((item) {
            final isSelected = _personalItemController.text == item;
            return ChoiceChip(
              label: Text(item),
              selected: isSelected,
              onSelected: (val) {
                if (val) _update(() => _personalItemController.text = item);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),

        CustomTextField(
          controller: _personalItemController,
          label: 'Item Name / নাস্তার বিবরণ *',
          hint: 'e.g. Biscuits, Tea, Afternoon Snacks',
          prefixIcon: Icons.local_cafe,
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter item name' : null,
        ),
        const SizedBox(height: 16),

        AmountField(
          controller: _personalAmountController,
          label: 'Amount (৳) *',
          validator: FinancialValidator.validateAmount,
        ),
        const SizedBox(height: 16),

        _buildPaidByDropdown(),
        const SizedBox(height: 16),

        _buildNoReceivableNotice(),
        const SizedBox(height: 16),

        CustomTextField(
          controller: _noteController,
          label: 'Note (Optional)',
          prefixIcon: Icons.notes,
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // Helper Widgets
  // -------------------------------------------------------------
}
