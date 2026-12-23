import 'package:flutter/material.dart';

class ExpenseReceiptUploadSection extends StatelessWidget {
  final String? receiptName;
  final VoidCallback onUpload;

  const ExpenseReceiptUploadSection({
    super.key,
    required this.receiptName,
    required this.onUpload,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onUpload,
      icon: const Icon(Icons.receipt_long),
      label: Text(
        receiptName != null
            ? 'Receipt: $receiptName'
            : 'Upload Receipt (Camera / Gallery)',
      ),
    );
  }
}

