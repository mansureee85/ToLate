import 'package:flutter/material.dart';
import '../../../shared/controllers/finance_provider.dart';
import '../presentation/screens/monthly_report_preview_screen.dart';

class MonthlyPdfReportService {
  static Future<void> openPreview(BuildContext context, FinanceProvider finance) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MonthlyReportPreviewScreen()),
    );
  }
}
