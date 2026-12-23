part of 'add_office_expense_screen.dart';

extension _AddOfficeExpenseTiles on _AddOfficeExpenseScreenState {
  Widget _buildDatePickerTile() {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Date', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      subtitle: Text(
        DateFormatter.formatShortDate(_selectedDate),
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      trailing: const Icon(Icons.calendar_today, size: 20),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime(2020),
          lastDate: DateTime(2035),
        );
        if (picked != null) _update(() => _selectedDate = picked);
      },
    );
  }

  Widget _buildPaidByDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _selectedPaidBy,
          decoration: const InputDecoration(labelText: 'Paid By (Account/Card used) *'),
          items: _paymentSources.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (val) => _update(() => _selectedPaidBy = val ?? AppConstants.accountMansurPocket),
        ),
        if (_selectedPaidBy == 'Other') ...[
          const SizedBox(height: 8),
          OtherTextField(
            controller: _customPaidByController,
            label: 'Custom Source',
            hint: 'Type custom wallet or source',
          ),
        ],
      ],
    );
  }

  Widget _buildNoReceivableNotice() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: Color(0xFF6B7280)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Personal expense at office. NO office receivable will be created.',
              style: TextStyle(fontSize: 12, color: Color(0xFF4B5563)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptPickerTile() {
    return InkWell(
      onTap: _pickReceipt,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFD1D5DB)),
        ),
        child: Row(
          children: [
            const Icon(Icons.receipt, color: Color(0xFF2563EB), size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _receiptPath != null ? 'Receipt: ${_receiptPath!.split("/").last}' : 'Attach Receipt (Optional)',
                style: TextStyle(
                  fontSize: 13,
                  color: _receiptPath != null ? const Color(0xFF1F2937) : const Color(0xFF6B7280),
                  fontWeight: _receiptPath != null ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            if (_receiptPath != null)
              IconButton(
                icon: const Icon(Icons.clear, size: 18, color: Colors.red),
                onPressed: () => _update(() => _receiptPath = null),
              )
            else
              const Icon(Icons.upload_file, size: 18, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
