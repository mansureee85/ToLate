import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/credit_card_model.dart';
import '../../domain/card_billing_cycle_calculator.dart';
import '../screens/card_statement_screen.dart';
import 'outstanding_breakdown_card.dart';

class CreditCardItemCard extends StatelessWidget {
  final CreditCardModel card;
  final VoidCallback onPay;
  final VoidCallback onCashAdvance;
  final VoidCallback? onEdit;

  const CreditCardItemCard({
    super.key,
    required this.card,
    required this.onPay,
    required this.onCashAdvance,
    this.onEdit,
  });

  List<Color> _cardGradient() {
    final lower = card.name.toLowerCase();
    if (lower.contains('meghna')) {
      return const [Color(0xFF004D40), Color(0xFF00897B)]; // Deep Emerald Teal
    }
    if (lower.contains('brac')) {
      return const [Color(0xFF1A237E), Color(0xFF3949AB)]; // Royal Indigo Navy
    }
    return const [Color(0xFF4A148C), Color(0xFF7B1FA2)]; // Rich Plum
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final summary = CardBillingCycleCalculator.calculate(
      card: card,
      allTransactions: finance.getAllTransactions(),
    );
    final colors = _cardGradient();

    return Column(
      children: [
        Card(
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CardStatementScreen(cardId: card.id)),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          card.name,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (onEdit != null)
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.white, size: 19),
                              onPressed: onEdit,
                              tooltip: 'কার্ড ও স্টেটমেন্ট তারিখ এডিট',
                              visualDensity: VisualDensity.compact,
                            ),
                          const Icon(Icons.credit_card, color: Colors.white70),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _metric('বকেয়া (DUE)', CurrencyFormatter.format(card.totalOutstanding), 18),
                      ),
                      Expanded(
                        child: _metric('বাকি লিমিট', CurrencyFormatter.format(card.availableLimit), 16, align: CrossAxisAlignment.center),
                      ),
                      Expanded(
                        child: _metric('মোট লিমিট', CurrencyFormatter.format(card.creditLimit), 16, align: CrossAxisAlignment.end),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('স্টেটমেন্ট তারিখ', style: TextStyle(color: Colors.white70, fontSize: 10)),
                              const SizedBox(height: 2),
                              Text(
                                'প্রতি মাসের ${card.statementDay} তারিখ',
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('বিল পরিশোধের শেষ তারিখ', style: TextStyle(color: Colors.white70, fontSize: 10), overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 2),
                              Text(
                                DateFormatter.formatShortDate(summary.currentDueDate),
                                style: const TextStyle(color: Color(0xFFFFE082), fontSize: 12.5, fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        OutstandingBreakdownCard(card: card),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.incomeGreen),
                onPressed: onPay,
                icon: const Icon(Icons.payment, size: 16),
                label: const Text('বিল পরিশোধ'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onCashAdvance,
                icon: const Icon(Icons.money, size: 16),
                label: const Text('ক্যাশ অ্যাডভান্স'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _metric(String label, String value, double size, {CrossAxisAlignment align = CrossAxisAlignment.start}) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 0.4)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: size)),
        ),
      ],
    );
  }
}
