import 'package:flutter/foundation.dart';
import 'receipt_parser.dart';

class ReceiptReviewController extends ChangeNotifier {
  final ParsedReceiptResult parsedResult;

  DateTime selectedDate;
  String merchant;
  String paidBy;
  String paymentMethod;
  List<ReceiptLineItem> items;
  double discount;
  double? originalSubtotal;
  int amountRevision = 0;
  bool isSaving = false;

  ReceiptReviewController({required this.parsedResult})
      : selectedDate = parsedResult.date,
        merchant = parsedResult.merchant ?? '',
        paidBy = parsedResult.paidBy ?? 'Mansur Pocket',
        paymentMethod = parsedResult.paymentMethod ?? 'Cash',
        discount = parsedResult.discount > 0 ? parsedResult.discount : 0.0,
        items = List.from(parsedResult.items) {
    _applyInitialDiscountIfNeeded();
  }

  void _applyInitialDiscountIfNeeded() {
    if (discount <= 0.005 || items.isEmpty) return;
    final itemsSum = items.fold(0.0, (sum, i) => sum + i.amount);
    if (itemsSum <= 0) return;

    final targetTotal = (parsedResult.totalAmount > 0 && parsedResult.totalAmount < itemsSum)
        ? parsedResult.totalAmount
        : (itemsSum - discount);
    if (targetTotal <= 0) return;

    // Only distribute if items appear to be pre-discount
    if ((itemsSum - targetTotal) >= (discount * 0.4)) {
      originalSubtotal = parsedResult.subtotal != null && parsedResult.subtotal! > 0
          ? parsedResult.subtotal!
          : itemsSum;
      _distributeTotalAcrossItems(targetTotal);
    } else {
      originalSubtotal = itemsSum + discount;
    }
  }

  void _distributeTotalAcrossItems(double targetTotal) {
    final currentSum = items.fold(0.0, (sum, i) => sum + i.amount);
    if (currentSum <= 0 || items.isEmpty) return;

    final factor = targetTotal / currentSum;
    double running = 0.0;
    int largestIdx = 0;
    for (int i = 0; i < items.length; i++) {
      if (items[i].amount > items[largestIdx].amount) largestIdx = i;
      final scaled = double.parse((items[i].amount * factor).toStringAsFixed(2));
      items[i].amount = scaled;
      running += scaled;
    }
    final diff = double.parse((targetTotal - running).toStringAsFixed(2));
    if (diff.abs() > 0 && items[largestIdx].amount + diff > 0) {
      items[largestIdx].amount = double.parse((items[largestIdx].amount + diff).toStringAsFixed(2));
    }
  }

  double get totalAmount => items.fold(0.0, (sum, i) => sum + i.amount);
  bool get hasDiscount => discount > 0.005;
  bool get canRound => (totalAmount - totalAmount.roundToDouble()).abs() > 0.005;

  void roundTotal() {
    if (items.isEmpty || !canRound) return;
    final target = totalAmount.roundToDouble();
    final diff = target - totalAmount;
    int largestIdx = 0;
    for (int i = 1; i < items.length; i++) {
      if (items[i].amount > items[largestIdx].amount) largestIdx = i;
    }
    final nextVal = double.parse((items[largestIdx].amount + diff).toStringAsFixed(2));
    if (nextVal > 0) {
      items[largestIdx].amount = nextVal;
      amountRevision++;
      notifyListeners();
    }
  }

  void updateItem(int index, ReceiptLineItem updated) {
    items[index] = updated;
    notifyListeners();
  }

  void removeItem(int index) {
    items.removeAt(index);
    notifyListeners();
  }

  void addItem(ReceiptLineItem item) {
    items.add(item);
    notifyListeners();
  }

  void setPaidBy(String val) {
    paidBy = val;
    notifyListeners();
  }

  void setPaymentMethod(String val) {
    paymentMethod = val;
    notifyListeners();
  }

  void setDate(DateTime dt) {
    selectedDate = dt;
    notifyListeners();
  }
}

