import 'dart:io';
import '../../../core/services/gemini_receipt_service.dart';
import '../../ai/voice/voice_split_parser.dart';

class ReceiptLineItem {
  String item;
  double? quantity;
  String? unit;
  double? unitPrice;
  double amount;
  String? category;
  String? forWhom;
  String confidence;

  ReceiptLineItem({
    required this.item,
    this.quantity,
    this.unit,
    this.unitPrice,
    required this.amount,
    this.category,
    this.forWhom,
    this.confidence = 'high',
  });
}

class ParsedReceiptResult {
  String? merchant;
  DateTime date;
  double totalAmount;
  double discount;
  double? subtotal;
  String? paymentMethod;
  String? paidBy;
  String? forWhom;
  String? category;
  String? itemSummary;
  String? note;
  List<ReceiptLineItem> items;
  String confidence;

  ParsedReceiptResult({
    this.merchant,
    required this.date,
    required this.totalAmount,
    this.discount = 0.0,
    this.subtotal,
    this.paymentMethod,
    this.paidBy,
    this.forWhom,
    this.category,
    this.itemSummary,
    this.note,
    required this.items,
    this.confidence = 'high',
  });
}

class ReceiptParser {
  static Future<ParsedReceiptResult> parseReceipt({String? filePath, String? ocrText}) async {
    if (filePath != null && File(filePath).existsSync()) {
      final data = await GeminiReceiptService.parseImage(File(filePath));
      if (data != null) {
        final merchant = data['merchant']?.toString().trim();
        final dateStr = data['date']?.toString().trim() ?? '';
        final parsedDate = dateStr.isNotEmpty ? (DateTime.tryParse(dateStr) ?? DateTime.now()) : DateTime.now();
        final total = (data['totalAmount'] is num) ? (data['totalAmount'] as num).toDouble() : 0.0;
        final rawSubtotal = (data['subtotal'] is num) ? (data['subtotal'] as num).toDouble() : 0.0;
        double discount = (data['discount'] is num) ? (data['discount'] as num).toDouble().abs() : 0.0;
        if (discount <= 0 && rawSubtotal > 0 && total > 0 && rawSubtotal > total + 0.01) {
          discount = double.parse((rawSubtotal - total).toStringAsFixed(2));
        }
        final category = data['category']?.toString().trim();
        final itemSummary = data['item']?.toString().trim();
        final note = data['note']?.toString().trim();
        final paidBy = data['paidBy']?.toString().trim();
        String detectedForWhom = data['forWhom']?.toString().trim() ?? '';
        if (detectedForWhom.isNotEmpty && detectedForWhom != 'Family' && detectedForWhom != 'Office') {
          detectedForWhom = VoiceSplitParser.normalizeMemberName(detectedForWhom);
        }
        if (detectedForWhom.isEmpty || detectedForWhom == 'Family') {
          final combinedText = '${merchant ?? ''} ${itemSummary ?? ''} ${note ?? ''}';
          final mentioned = VoiceSplitParser.detectMentionedMembers(combinedText);
          if (mentioned.isNotEmpty) detectedForWhom = mentioned.first;
        }
        if (detectedForWhom.isEmpty) detectedForWhom = 'Family';

        final items = <ReceiptLineItem>[];
        if (data['items'] is List) {
          for (final raw in (data['items'] as List)) {
            if (raw is! Map) continue;
            final amt = (raw['amount'] is num) ? (raw['amount'] as num).toDouble() : 0.0;
            if (amt <= 0) continue;
            final rawItemFor = raw['forWhom']?.toString().trim() ?? '';
            final itemFor = (rawItemFor.isNotEmpty && rawItemFor != 'Family')
                ? VoiceSplitParser.normalizeMemberName(rawItemFor)
                : detectedForWhom;
            items.add(ReceiptLineItem(
              item: (raw['item'] ?? 'Item').toString(),
              quantity: (raw['quantity'] is num) ? (raw['quantity'] as num).toDouble() : null,
              unit: raw['unit']?.toString(),
              unitPrice: (raw['unitPrice'] is num) ? (raw['unitPrice'] as num).toDouble() : null,
              amount: amt,
              category: raw['category']?.toString() ?? category ?? 'Grocery',
              forWhom: itemFor,
            ));
          }
        }

        return ParsedReceiptResult(
          merchant: (merchant != null && merchant.isNotEmpty) ? merchant : null,
          date: parsedDate,
          totalAmount: total > 0 ? total : items.fold(0.0, (s, i) => s + i.amount),
          discount: discount,
          subtotal: rawSubtotal > 0 ? rawSubtotal : null,
          paidBy: (paidBy != null && paidBy.isNotEmpty) ? paidBy : null,
          forWhom: detectedForWhom,
          category: (category != null && category.isNotEmpty) ? category : null,
          itemSummary: (itemSummary != null && itemSummary.isNotEmpty) ? itemSummary : null,
          note: (note != null && note.isNotEmpty) ? note : null,
          items: items,
        );
      }
    }

    return ParsedReceiptResult(
      date: DateTime.now(),
      totalAmount: 0.0,
      discount: 0.0,
      items: const [],
      confidence: 'low',
    );
  }
}
