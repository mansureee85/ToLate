import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../expense/ai/receipt_parser.dart';
import '../../../expense/ai/receipt_review_screen.dart';

class ReceiptScanScreen extends StatefulWidget {
  const ReceiptScanScreen({super.key});

  @override
  State<ReceiptScanScreen> createState() => _ReceiptScanScreenState();
}

class _ReceiptScanScreenState extends State<ReceiptScanScreen> {
  final _picker = ImagePicker();
  bool _isProcessing = false;

  Future<void> _pickAndProcessReceipt(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 90);
    if (picked == null) return;

    setState(() => _isProcessing = true);
    final parsed = await ReceiptParser.parseReceipt(filePath: picked.path);
    if (!mounted) return;
    setState(() => _isProcessing = false);

    final items = parsed.items.isNotEmpty
        ? parsed.items
        : [
            ReceiptLineItem(
              item: parsed.itemSummary ?? parsed.merchant ?? 'রিসিট খরচ',
              amount: parsed.totalAmount,
              category: parsed.category ?? 'Grocery',
              forWhom: parsed.forWhom ?? 'Family',
            ),
          ];

    final reviewData = ParsedReceiptResult(
      merchant: parsed.merchant,
      date: parsed.date,
      totalAmount: parsed.totalAmount,
      discount: parsed.discount,
      subtotal: parsed.subtotal,
      paidBy: parsed.paidBy,
      forWhom: parsed.forWhom,
      category: parsed.category,
      itemSummary: parsed.itemSummary,
      note: parsed.note,
      items: items,
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ReceiptReviewScreen(parsedResult: reviewData, imagePath: picked.path),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Receipt / Bill AI')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CircleAvatar(
              radius: 48,
              backgroundColor: AppColors.primary.withOpacity(0.08),
              child: const Icon(Icons.document_scanner, size: 48, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            const Text(
              'AI Receipt & Bill Scanner',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'রিসিট, ক্যাশ মেমো বা টিকিটের ছবি দিন — Gemini AI বাংলা ও ইংরেজি ছবি সরাসরি পড়ে আইটেম ও টাকা বের করে দেবে।',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            if (_isProcessing) ...[
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 16),
              const Text('✨ Gemini AI রিসিট পড়ছে...', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600)),
            ] else ...[
              FilledButton.icon(
                onPressed: () => _pickAndProcessReceipt(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Camera / ছবি তুলুন'),
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _pickAndProcessReceipt(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Gallery থেকে রিসিট দিন'),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
