import 'package:flutter/material.dart';
import '../../services/receipt_image_helper.dart';

class ReceiptUploadSection extends StatelessWidget {
  final String? receiptName;
  final VoidCallback onScanAI;
  final ValueChanged<String?> onReceiptChanged;

  const ReceiptUploadSection({
    super.key,
    required this.receiptName,
    required this.onScanAI,
    required this.onReceiptChanged,
  });

  void _showUploadOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'Upload Receipt / ভাউচার যুক্ত করুন',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Color(0xFF3F51B5)),
              title: const Text('Camera'),
              onTap: () async {
                Navigator.pop(ctx);
                final path = await ReceiptImageHelper.pickImageFromCamera();
                if (path != null) onReceiptChanged(path);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Color(0xFF3F51B5)),
              title: const Text('Gallery'),
              onTap: () async {
                Navigator.pop(ctx);
                final path = await ReceiptImageHelper.pickImageFromGallery();
                if (path != null) onReceiptChanged(path);
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome, color: Color(0xFF7C3AED)),
              title: const Text('Scan with AI (Receipt Reader)'),
              subtitle: const Text('Auto-extract items, amounts, merchant & category'),
              onTap: () {
                Navigator.pop(ctx);
                onScanAI();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Icon(
            receiptName != null ? Icons.check_circle : Icons.receipt_long,
            color: receiptName != null ? Colors.green : Colors.grey,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  receiptName != null ? 'Receipt Attached' : 'Receipt / ভাউচার',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                Text(
                  receiptName != null ? receiptName! : 'Upload image or Scan with AI',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => _showUploadOptions(context),
            icon: Icon(receiptName != null ? Icons.edit : Icons.upload_file, size: 16),
            label: Text(receiptName != null ? 'Change' : 'Upload'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              textStyle: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

