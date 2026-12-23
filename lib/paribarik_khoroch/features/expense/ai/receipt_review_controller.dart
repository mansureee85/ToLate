import 'package:flutter/foundation.dart';
import 'receipt_parser.dart';

class ReceiptReviewController extends ChangeNotifier {
  final ParsedReceiptResult parsedResult;

  DateTime selectedDate;
  String merchant;
  String paidBy;
  String paymentMethod;
  List<ReceiptLineItem> items;
  bool isSaving = false;

  ReceiptReviewController({required this.parsedResult})
      : selectedDate = parsedResult.date,
        merchant = parsedResult.merchant ?? '',
        paidBy = parsedResult.paidBy ?? 'Mansur Pocket',
        paymentMethod = parsedResult.paymentMethod ?? 'Cash',
        items = List.from(parsedResult.items);

  double get totalAmount => items.fold(0.0, (sum, i) => sum + i.amount);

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

