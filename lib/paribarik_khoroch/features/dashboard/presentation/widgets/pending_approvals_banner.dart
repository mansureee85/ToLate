import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/enums/transaction_type.dart';

class PendingApprovalsBanner extends StatelessWidget {
  final List<TransactionModel> pendingTransactions;
  final void Function(String id) onConfirm;
  final void Function(String id) onReject;

  const PendingApprovalsBanner({
    super.key,
    required this.pendingTransactions,
    required this.onConfirm,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    if (pendingTransactions.isEmpty) return const SizedBox.shrink();

    return Column(
      children: pendingTransactions.map((tx) {
        final isLoan = tx.type == TransactionType.loanRepayment;
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
            boxShadow: [
              BoxShadow(color: Colors.amber.withOpacity(0.12), blurRadius: 8, offset: const Offset(0, 3)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.notifications_active, size: 20, color: Color(0xFFD97706)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isLoan ? 'লোনের কিস্তি কনফার্মেশন' : 'অপেক্ষমাণ লেনদেন কনফার্মেশন',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                isLoan
                    ? '${tx.paidBy} অ্যাকাউন্ট থেকে কি লোনের কিস্তি ${CurrencyFormatter.format(tx.amount)} কেটে নেওয়া হয়েছে?'
                    : '${tx.item ?? tx.category ?? "লেনদেন"}: ${CurrencyFormatter.format(tx.amount)} (${tx.paidBy}) অনুমোদন করবেন?',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, height: 1.3),
              ),
              const SizedBox(height: 4),
              Text(
                isLoan
                    ? 'হ্যাঁ চাপলে ${tx.paidBy}-এর ব্যালেন্স থেকে স্বয়ংক্রিয়ভাবে মাইনাস হবে।'
                    : 'অনুমোদন করলে ব্যালেন্সে যুক্ত হবে।',
                style: const TextStyle(fontSize: 12, color: Color(0xFF78350F)),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.grey.shade700,
                      side: BorderSide(color: Colors.grey.shade400),
                    ),
                    onPressed: () => onReject(tx.id),
                    child: const Text('না / পরে জানাব'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.incomeGreen),
                    icon: const Icon(Icons.check, size: 16),
                    onPressed: () {
                      onConfirm(tx.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${tx.paidBy} থেকে ${CurrencyFormatter.format(tx.amount)} লোনের কিস্তি পরিশোধ হিসেবে মাইনাস করা হয়েছে।'),
                          backgroundColor: AppColors.incomeGreen,
                        ),
                      );
                    },
                    label: const Text('হ্যাঁ, কেটেছে'),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
