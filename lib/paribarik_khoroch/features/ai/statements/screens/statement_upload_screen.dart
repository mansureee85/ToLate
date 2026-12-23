import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/gemini_statement_service.dart';
import '../../../../core/services/pdf_unlock_helper.dart';
import '../../../expense/presentation/screens/expense_entry_screen.dart';
import '../../../transport/presentation/screens/add_transport_screen.dart';
import 'statement_review_screen.dart';

class StatementUploadScreen extends StatefulWidget {
  const StatementUploadScreen({super.key});

  @override
  State<StatementUploadScreen> createState() => _StatementUploadScreenState();
}

class _StatementUploadScreenState extends State<StatementUploadScreen> {
  bool _isProcessing = false;
  final _imagePicker = ImagePicker();

  Future<void> _pickPdf() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    final path = files.isNotEmpty ? files.first.path : null;
    if (path == null || !mounted) return;
    final file = File(path);
    final bytes = await file.readAsBytes();
    if (!mounted) return;

    if (PdfUnlockHelper.isPasswordProtected(bytes)) {
      final unlockedText = await _askPdfPasswordAndUnlock(bytes);
      if (unlockedText == null || !mounted) return;
      await _processFile(file, extractedText: unlockedText);
    } else {
      await _processFile(file);
    }
  }

  Future<String?> _askPdfPasswordAndUnlock(Uint8List bytes) async {
    final ctrl = TextEditingController();
    bool obscure = true;
    String? errorMsg;

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.lock_outline, color: AppColors.cardIndigo, size: 22),
              SizedBox(width: 8),
              Text('PDF পাসওয়ার্ড দিন', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'এই ব্যাংক/কার্ড স্টেটমেন্টটি পাসওয়ার্ড লক করা। পাসওয়ার্ড দিলে ফোনের ভেতরেই আনলক করে AI পড়বে।',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                obscureText: obscure,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'পাসওয়ার্ড (Password)',
                  errorText: errorMsg,
                  border: const OutlineInputBorder(),
                  isDense: true,
                  suffixIcon: IconButton(
                    icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, size: 19),
                    onPressed: () => setS(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('বাতিল')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.cardIndigo),
              onPressed: () {
                final pwd = ctrl.text.trim();
                if (pwd.isEmpty) {
                  setS(() => errorMsg = 'পাসওয়ার্ড লিখুন');
                  return;
                }
                final text = PdfUnlockHelper.unlockAndExtractText(bytes, pwd);
                if (text == null) {
                  setS(() => errorMsg = 'পাসওয়ার্ড সঠিক নয় — আবার চেষ্টা করুন');
                  return;
                }
                Navigator.pop(ctx, text);
              },
              child: const Text('আনলক করুন'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final picked = await _imagePicker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (picked != null && mounted) await _processFile(File(picked.path));
  }

  Future<void> _processFile(File file, {String? extractedText}) async {
    setState(() => _isProcessing = true);
    final result = await GeminiStatementService.parseFile(file, extractedText: extractedText);
    if (!mounted) return;
    setState(() => _isProcessing = false);

    if (result.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ফাইল থেকে কোনো লেনদেন পড়া যায়নি।')),
      );
      return;
    }

    final detectedSource = result.detectedSource;

    if (result.items.length == 1) {
      final item = result.items.first;
      if (item.isTransport) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => AddTransportScreen(
              initialFare: item.amount,
              initialDate: item.date,
              initialFrom: item.fromLocation,
              initialTo: item.toLocation,
              initialMode: item.transportMode ?? (item.merchant.toLowerCase().contains('rail') ? 'train' : null),
              initialPaidBy: detectedSource,
              initialNote: item.merchant,
            ),
          ),
        );
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ExpenseEntryScreen(
            initialAmount: item.amount,
            initialDate: item.date,
            initialCategory: item.category,
            initialForWhom: item.forWhom,
            initialItem: item.merchant,
            initialPaidBy: detectedSource,
          ),
        ),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => StatementReviewScreen(
          cardOrBankName: detectedSource ?? AppConstants.accountMansurPocket,
          items: result.items,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('স্টেটমেন্ট / টিকিট AI')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CircleAvatar(
              radius: 44,
              backgroundColor: AppColors.cardIndigo.withOpacity(0.1),
              child: const Icon(Icons.picture_as_pdf, size: 44, color: AppColors.cardIndigo),
            ),
            const SizedBox(height: 18),
            const Text(
              'PDF বা ছবি আপলোড করুন',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            if (_isProcessing) ...[
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 14),
              const Text('✨ AI ফাইল পড়ছে...', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600)),
            ] else ...[
              FilledButton.icon(
                onPressed: _pickPdf,
                icon: const Icon(Icons.upload_file),
                label: const Text('PDF আপলোড করুন'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.cardIndigo,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.image),
                label: const Text('ছবি / স্ক্রিনশট দিন'),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
