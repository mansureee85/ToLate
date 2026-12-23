import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tolate/paribarik_khoroch/features/office/data/models/office_expense_type.dart';
import 'package:tolate/paribarik_khoroch/features/office/presentation/widgets/office_type_selector.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';
import '../controllers/expense_form_controller.dart';
import 'category_selector.dart';
import 'dynamic_category_fields.dart';
import 'expense_date_field.dart';
import 'for_whom_selector.dart';
import 'item_selector.dart';
import 'note_field.dart';
import 'other_custom_field.dart';
import 'paid_by_selector.dart';
import 'payment_method_selector.dart';
import 'quantity_selector.dart';
import 'receipt_upload_section.dart';
import 'unit_price_field.dart';
import 'unit_selector.dart';

class ExpenseFormBody extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final ExpenseFormController controller;
  final VoidCallback onUiChanged;
  final VoidCallback? onScanAI;
  final ValueChanged<String?>? onReceiptPicked;

  const ExpenseFormBody({
    super.key,
    required this.formKey,
    required this.controller,
    required this.onUiChanged,
    this.onScanAI,
    this.onReceiptPicked,
  });

  @override
  Widget build(BuildContext context) {
    final kind = DynamicCategoryFields.resolveKind(controller.selectedCategory);
    return Form(
      key: formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          // Exact same clean Voice-style Card layout (no blue Total Amount hero box)
          Card(
            elevation: 2,
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: controller.amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      labelText: 'Amount (টাকার পরিমাণ ৳) *',
                      prefixText: '৳ ',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim()) ?? 0;
                      return n <= 0 ? 'সঠিক টাকা লিখুন' : null;
                    },
                  ),
                  const SizedBox(height: 14),
                  ExpenseDateField(date: controller.selectedDate, onDateChanged: controller.setDate),
                  const SizedBox(height: 14),
                  ForWhomSelector(selectedPerson: controller.selectedForWhom, onSelected: controller.setForWhom),
                  if (controller.selectedForWhom == 'Other') ...[
                    const SizedBox(height: 10),
                    OtherCustomField(controller: controller.customForWhomController, label: 'Person Name'),
                  ],
                  if (controller.selectedForWhom == 'Office') ...[
                    const SizedBox(height: 12),
                    OfficeTypeSelector(
                      selectedType: controller.officeExpenseType,
                      onTypeSelected: (t) {
                        controller.setOfficeExpenseType(t);
                        if (t == OfficeExpenseType.reimbursable) {
                          controller.setCategory('Office');
                        } else if (t == OfficeExpenseType.personal) {
                          controller.setCategory('Office Personal');
                        }
                        onUiChanged();
                      },
                    ),
                  ],
                  const SizedBox(height: 14),
                  CategorySelector(
                    forWhom: controller.selectedForWhom,
                    selectedCategory: controller.selectedCategory,
                    onSelected: controller.setCategory,
                  ),
                  if (controller.selectedCategory == 'Other') ...[
                    const SizedBox(height: 10),
                    OtherCustomField(controller: controller.customCategoryController, label: 'Category Name'),
                  ],
                  const SizedBox(height: 14),
                  PaidBySelector(selectedPaidBy: controller.selectedPaidBy, onSelected: controller.setPaidBy),
                  if (controller.selectedPaidBy == 'Other') ...[
                    const SizedBox(height: 10),
                    OtherCustomField(controller: controller.customPaidByController, label: 'Payment Source'),
                    const SizedBox(height: 10),
                    PaymentMethodSelector(
                      selectedPaymentMethod: controller.selectedPaymentMethod,
                      onSelected: controller.setPaymentMethod,
                    ),
                    if (controller.selectedPaymentMethod == 'Other') ...[
                      const SizedBox(height: 10),
                      OtherCustomField(controller: controller.customPaymentMethodController, label: 'Payment Method'),
                    ],
                  ],
                  const SizedBox(height: 14),
                  if (kind != ExpenseFormKind.bazar)
                    DynamicCategoryFields(
                      key: ValueKey(controller.selectedCategory),
                      category: controller.selectedCategory,
                      kind: kind,
                      itemController: controller.itemController,
                      noteController: controller.noteController,
                      onChanged: onUiChanged,
                    )
                  else ...[
                    Row(children: [
                      Expanded(flex: 4, child: QuantitySelector(controller: controller.quantityController, onChanged: controller.calculateAmount)),
                      const SizedBox(width: 8),
                      Expanded(flex: 4, child: UnitSelector(selectedUnit: controller.selectedUnit, onSelected: controller.setUnit)),
                      const SizedBox(width: 8),
                      Expanded(flex: 5, child: UnitPriceField(controller: controller.unitPriceController, onChanged: controller.calculateAmount)),
                    ]),
                    if (controller.selectedUnit == 'Other') ...[
                      const SizedBox(height: 10),
                      OtherCustomField(controller: controller.customUnitController, label: 'Unit Name'),
                    ],
                    const SizedBox(height: 12),
                    ItemSelector(controller: controller.itemController, onSelected: (_) => onUiChanged()),
                    if (controller.itemController.text.trim() == 'Other') ...[
                      const SizedBox(height: 10),
                      OtherCustomField(controller: controller.customItemController, label: 'Item Name'),
                    ],
                    const SizedBox(height: 10),
                    _buildMegaBazarSwitch(),
                  ],
                  const SizedBox(height: 14),
                  NoteField(controller: controller.noteController),
                  if (onScanAI != null) ...[
                    const SizedBox(height: 12),
                    ReceiptUploadSection(
                      receiptName: controller.receiptUrl,
                      onScanAI: onScanAI!,
                      onReceiptChanged: onReceiptPicked ?? controller.setReceipt,
                    ),
                  ],
                  const SizedBox(height: 10),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller.amountController,
                    builder: (ctx, val, _) {
                      final amt = double.tryParse(val.text.trim()) ?? 0.0;
                      final finance = ctx.watch<FinanceProvider?>();
                      if (finance == null) return const SizedBox.shrink();
                      return BalanceImpactPreviewBox(
                        finance: finance,
                        sourceName: controller.selectedPaidBy,
                        amount: amt,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMegaBazarSwitch() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: controller.isMonthlyMegaBazar ? const Color(0xFFEFF6FF) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: controller.isMonthlyMegaBazar ? const Color(0xFF3B82F6) : Colors.grey.shade300),
      ),
      child: Row(children: [
        Icon(Icons.shopping_cart_checkout, size: 19, color: controller.isMonthlyMegaBazar ? const Color(0xFF1D4ED8) : Colors.grey.shade600),
        const SizedBox(width: 8),
        const Expanded(
          child: Text('Monthly Mega Bazar (মাসিক বড় বাজার)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
        ),
        Switch(value: controller.isMonthlyMegaBazar, activeThumbColor: const Color(0xFF1D4ED8), onChanged: controller.setIsMonthlyMegaBazar),
      ]),
    );
  }
}
