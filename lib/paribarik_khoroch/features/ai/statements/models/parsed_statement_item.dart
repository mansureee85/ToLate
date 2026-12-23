class ParsedStatementItem {
  DateTime date;
  String merchant;
  double amount;
  String category;
  String forWhom;
  String? fromLocation;
  String? toLocation;
  String? transportMode;
  bool isConfirmed;

  ParsedStatementItem({
    required this.date,
    required this.merchant,
    required this.amount,
    this.category = 'Other',
    this.forWhom = 'Family',
    this.fromLocation,
    this.toLocation,
    this.transportMode,
    this.isConfirmed = false,
  });

  bool get isTransport =>
      category.toLowerCase().contains('transport') ||
      category.toLowerCase().contains('ticket') ||
      (fromLocation != null && fromLocation!.trim().isNotEmpty) ||
      (toLocation != null && toLocation!.trim().isNotEmpty);
}

class ParsedStatementResult {
  final String? detectedSource;
  final List<ParsedStatementItem> items;

  const ParsedStatementResult({
    this.detectedSource,
    required this.items,
  });
}
