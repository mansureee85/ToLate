import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../ai/voice/voice_loan_parser.dart';

class LoanRemainingPreviewBox extends StatelessWidget {
  final String lenderName;
  final double currentRemaining;
  final double payAmount;

  const LoanRemainingPreviewBox({
    super.key,
    required this.lenderName,
    required this.currentRemaining,
    required this.payAmount,
  });

  static Widget fromVoice({
    required FinanceProvider finance,
    required String lenderText,
    required double payAmount,
    required String rawSpokenText,
  }) {
    final cleanLender = lenderText.trim();
    double before = 0;
    String displayName = cleanLender.isNotEmpty ? cleanLender : 'লোন';

    if (cleanLender.isNotEmpty) {
      final lower = cleanLender.toLowerCase();
      final matched = finance.loans.where((l) {
        final ll = l.lender.toLowerCase();
        return ll.contains(lower) || lower.contains(ll);
      }).firstOrNull;
      if (matched != null) {
        displayName = matched.lender;
        before = (matched.openingBalance - matched.paidAmount).clamp(0.0, double.infinity);
      }
    }

    if (before <= 0 && rawSpokenText.trim().isNotEmpty) {
      final totalSpoken = VoiceLoanParser.extractAmountWithUnits(rawSpokenText);
      if (totalSpoken > payAmount && totalSpoken > 0) {
        before = totalSpoken;
      }
    }

    if (before <= 0) return const SizedBox.shrink();
    return LoanRemainingPreviewBox(
      lenderName: displayName,
      currentRemaining: before,
      payAmount: payAmount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final after = (currentRemaining - payAmount).clamp(0.0, double.infinity);
    final isCleared = after <= 0.01 && payAmount > 0;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.purple.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hourglass_bottom, size: 15, color: AppColors.liabilityPurple),
              const SizedBox(width: 6),
              const Text(
                'লোনের বাকি (আগে ➔ পরে)',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.liabilityPurple),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  lenderName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    CurrencyFormatter.format(currentRemaining),
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 5),
                    child: Icon(Icons.arrow_forward, size: 14, color: AppColors.liabilityPurple),
                  ),
                  Text(
                    isCleared ? 'পরিশোধিত (৳0)' : CurrencyFormatter.format(after),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: isCleared ? AppColors.incomeGreen : AppColors.liabilityPurple,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
