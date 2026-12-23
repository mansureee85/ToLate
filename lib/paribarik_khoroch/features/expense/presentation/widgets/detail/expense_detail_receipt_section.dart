import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../../core/constants/brand_colors.dart';

class ExpenseDetailReceiptSection extends StatelessWidget {
  final String? receiptUrl;
  final Function(String) onZoom;

  const ExpenseDetailReceiptSection({
    super.key,
    required this.receiptUrl,
    required this.onZoom,
  });

  @override
  Widget build(BuildContext context) {
    final hasReceipt = receiptUrl != null && receiptUrl!.isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BrandColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Receipt', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: BrandColors.textSecondary)),
          const SizedBox(height: 10),
          if (hasReceipt)
            InkWell(
              onTap: () => onZoom(receiptUrl!),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 140,
                  width: double.infinity,
                  color: const Color(0xFFF1F5F9),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      receiptUrl!.startsWith('http')
                          ? Image.network(receiptUrl!, fit: BoxFit.cover, width: double.infinity)
                          : Image.file(File(receiptUrl!), fit: BoxFit.cover, width: double.infinity),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.zoom_in, color: Colors.white, size: 16),
                            SizedBox(width: 4),
                            Text('Tap to zoom', style: TextStyle(color: Colors.white, fontSize: 11)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            const Text('No receipt attached', style: TextStyle(fontSize: 13, color: BrandColors.textTertiary)),
        ],
      ),
    );
  }
}

