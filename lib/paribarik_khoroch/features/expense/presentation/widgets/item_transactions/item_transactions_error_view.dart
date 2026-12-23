import 'package:flutter/material.dart';
import '../../../../../core/constants/brand_colors.dart';

class ItemTransactionsErrorView extends StatelessWidget {
  final String error;
  final int retryCount;
  final int maxRetries;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  const ItemTransactionsErrorView({
    super.key,
    required this.error,
    required this.retryCount,
    required this.maxRetries,
    required this.onRetry,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(color: BrandColors.textPrimary, fontSize: 14),
            ),
            const SizedBox(height: 16),
            if (retryCount < maxRetries)
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text('Retry (${retryCount + 1}/$maxRetries)'),
              )
            else
              OutlinedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Go Back'),
              ),
          ],
        ),
      ),
    );
  }
}

