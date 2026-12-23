class ParsedReceiptItem {
  String item;
  double quantity;
  String unit;
  double unitPrice;
  double total;
  String category;
  String forWhom;
  String confidence; // High, Medium, Low

  ParsedReceiptItem({
    required this.item,
    this.quantity = 1,
    this.unit = 'pc',
    required this.unitPrice,
    required this.total,
    this.category = 'Grocery',
    this.forWhom = 'Family',
    this.confidence = 'High',
  });
}

