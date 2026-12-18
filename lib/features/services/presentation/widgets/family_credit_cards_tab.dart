import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../app/app_text_styles.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/ai_config_service.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_labeled_field.dart';
import '../../../../core/widgets/voice_input_sheet.dart';
import '../../../../data/repositories/family_finance_repository.dart';

/// Credit Cards tab inside FamilyFinanceScreen (adapted from Paribarik Khoroch).
class FamilyCreditCardsTab extends StatelessWidget {
  const FamilyCreditCardsTab({super.key});

  void _openAddOrEditCardDialog(BuildContext context, {FamilyCreditCard? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final limitCtrl = TextEditingController(
      text: existing != null ? existing.creditLimit.toStringAsFixed(0) : '100000',
    );
    final openingCtrl = TextEditingController(
      text: existing != null ? existing.openingOutstanding.toStringAsFixed(0) : '0',
    );
    final stmtDayCtrl = TextEditingController(
      text: existing != null ? existing.statementDay.toString() : '15',
    );
    final dueDayCtrl = TextEditingController(
      text: existing != null ? existing.dueDay.toString() : '5',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null
              ? ctx.tr('নতুন ক্রেডিট কার্ড যুক্ত করুন', 'Add Credit Card')
              : ctx.tr('কার্ড এডিট করুন', 'Edit Credit Card'),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLabeledField(
                label: ctx.tr('কার্ড / ব্যাংকের নাম', 'Card / Bank Name'),
                child: TextField(
                  controller: nameCtrl,
                  decoration: AppLabeledField.decoration(
                    hint: ctx.tr('যেমন: BRAC Bank Visa / City Amex', 'e.g. BRAC Bank Visa / City Amex'),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('ক্রেডিট লিমিট (৳)', 'Credit Limit (BDT)'),
                child: TextField(
                  controller: limitCtrl,
                  keyboardType: TextInputType.number,
                  decoration: AppLabeledField.decoration(hint: '100000'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: AppLabeledField(
                      label: ctx.tr('স্টেটমেন্ট তারিখ', 'Statement Day'),
                      child: TextField(
                        controller: stmtDayCtrl,
                        keyboardType: TextInputType.number,
                        decoration: AppLabeledField.decoration(hint: '15'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppLabeledField(
                      label: ctx.tr('বিলের শেষ তারিখ', 'Due Day'),
                      child: TextField(
                        controller: dueDayCtrl,
                        keyboardType: TextInputType.number,
                        decoration: AppLabeledField.decoration(hint: '5'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('পূর্বের বকেয়া (৳)', 'Opening Outstanding (BDT)'),
                child: TextField(
                  controller: openingCtrl,
                  keyboardType: TextInputType.number,
                  decoration: AppLabeledField.decoration(hint: '0'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final limit = double.tryParse(limitCtrl.text.trim()) ?? 100000;
              final opening = double.tryParse(openingCtrl.text.trim()) ?? 0;
              final stmtDay = (int.tryParse(stmtDayCtrl.text.trim()) ?? 15).clamp(1, 28);
              final dueDay = (int.tryParse(dueDayCtrl.text.trim()) ?? 5).clamp(1, 31);
              final repo = context.read<FamilyFinanceRepository>();

              if (existing == null) {
                await repo.addCreditCard(
                  name: name,
                  creditLimit: limit,
                  openingOutstanding: opening,
                  statementDay: stmtDay,
                  dueDay: dueDay,
                );
              } else {
                await repo.updateCreditCard(
                  existing.copyWith(
                    name: name,
                    creditLimit: limit,
                    openingOutstanding: opening,
                    statementDay: stmtDay,
                    dueDay: dueDay,
                  ),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('সংরক্ষণ', 'Save')),
          ),
        ],
      ),
    );
  }

  void _openCardTxDialog(
    BuildContext context, {
    required FamilyCreditCard card,
    required CreditCardTxType type,
  }) {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    String titleFor(BuildContext ctx) {
      switch (type) {
        case CreditCardTxType.purchase:
          return ctx.tr('কার্ডে কেনাকাটা (${card.name})', 'Card Purchase (${card.name})');
        case CreditCardTxType.cashAdvance:
          return ctx.tr('ক্যাশ অ্যাডভান্স (${card.name})', 'Cash Advance (${card.name})');
        case CreditCardTxType.payment:
          return ctx.tr('কার্ড বিল পরিশোধ (${card.name})', 'Pay Card Bill (${card.name})');
        case CreditCardTxType.reward:
          return ctx.tr('রিওয়ার্ড পয়েন্ট যোগ (${card.name})', 'Add Reward Points (${card.name})');
        case CreditCardTxType.charge:
          return ctx.tr('ব্যাংক চার্জ যোগ (${card.name})', 'Add Bank Charge (${card.name})');
      }
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titleFor(ctx), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLabeledField(
                label: ctx.tr('টাকার পরিমাণ (৳)', 'Amount (BDT)'),
                child: TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: AppLabeledField.decoration(hint: '3500'),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('বিবরণ / নোট', 'Note'),
                child: TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: AppLabeledField.decoration(
                    hint: ctx.tr('যেমন: শপিং / সুপারশপ / বিল পরিশোধ', 'e.g. Supershop / Bill payment'),
                  ).copyWith(
                    suffixIcon: ctx.read<AiConfigService>().isVoiceEnabled
                        ? IconButton(
                            icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 19),
                            onPressed: () async {
                              final spoken = await VoiceInputSheet.dictateText(
                                ctx,
                                title: ctx.trRead('কার্ড লেনদেনের বিবরণ বলুন', 'Speak Card Transaction Note'),
                                exampleHint: ctx.trRead('কী বাবদ কার্ড ব্যবহার হয়েছে বলুন', 'Say what this transaction is for'),
                                fieldHint: 'Credit card transaction note',
                                samplePhrases: const [
                                  'সুপারশপ থেকে মাসিক বাজার',
                                  'ক্রেডিট কার্ডের মাসিক বিল পরিশোধ',
                                  'জরুরি ক্যাশ অ্যাডভান্স উত্তোলন',
                                ],
                              );
                              if (spoken != null && spoken.isNotEmpty) {
                                noteCtrl.text = spoken;
                              }
                            },
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
              if (amt <= 0) return;
              await context.read<FamilyFinanceRepository>().recordCardTransaction(
                    cardId: card.id,
                    type: type,
                    amount: amt,
                    note: noteCtrl.text,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('সংরক্ষণ', 'Save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<FamilyFinanceRepository>();
    final totalDue = repo.totalCreditCardOutstanding;
    final totalLimit = repo.totalCreditCardLimit;
    final overallUtil = totalLimit > 0 ? (totalDue / totalLimit).clamp(0.0, 1.0) : 0.0;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Credit Card Overview Banner
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E293B), Color(0xFF334155)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.credit_card_rounded, color: Colors.amberAccent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.tr('মোট ক্রেডিট কার্ড বকেয়া', 'Total Credit Card Outstanding'),
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '৳ ${totalDue.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: overallUtil,
                minHeight: 6,
                borderRadius: BorderRadius.circular(4),
                backgroundColor: Colors.white24,
                color: overallUtil > 0.8
                    ? Colors.redAccent
                    : overallUtil > 0.5
                        ? Colors.amberAccent
                        : Colors.greenAccent,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    context.tr(
                      'মোট লিমিট: ৳${totalLimit.toStringAsFixed(0)}',
                      'Total Limit: ৳${totalLimit.toStringAsFixed(0)}',
                    ),
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  Text(
                    context.tr(
                      'ব্যবহার: ${(overallUtil * 100).toStringAsFixed(0)}%',
                      'Used: ${(overallUtil * 100).toStringAsFixed(0)}%',
                    ),
                    style: const TextStyle(
                      color: Colors.amberAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          icon: const Icon(Icons.add_card_rounded, size: 18),
          label: Text(context.tr('নতুন ক্রেডিট কার্ড যুক্ত করুন', 'Add Credit Card')),
          onPressed: () => _openAddOrEditCardDialog(context),
        ),
        const SizedBox(height: 12),
        if (repo.creditCards.isEmpty)
          AppEmptyState(
            icon: Icons.credit_card_off_outlined,
            title: context.tr('কোনো ক্রেডিট কার্ড যুক্ত নেই', 'No Credit Cards Added'),
            message: context.tr(
              'আপনার ব্যাংকের ক্রেডিট কার্ড যুক্ত করে লিমিট, স্টেটমেন্ট, কেনাকাটা ও বিল পরিশোধের হিসাব রাখুন।',
              'Add your bank credit cards to track limits, billing cycles, purchases, cash advances & bill payments.',
            ),
          )
        else
          ...repo.creditCards.map((card) {
            final summary = repo.calculateBillingSummary(card);
            final util = card.utilizationRatio;
            final utilColor = util > 0.8
                ? AppColors.error
                : util > 0.5
                    ? Colors.orange.shade700
                    : AppColors.primary;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.credit_card_rounded, color: AppColors.primary, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            card.name,
                            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 19),
                          tooltip: context.tr('এডিট', 'Edit'),
                          onPressed: () => _openAddOrEditCardDialog(context, existing: card),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.error),
                          tooltip: context.tr('মুছুন', 'Delete'),
                          onPressed: () => repo.deleteCreditCard(card.id),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _MiniChip(
                          label: context.tr(
                            'স্টেটমেন্ট: ${card.statementDay} তারিখ',
                            'Statement: Day ${card.statementDay}',
                          ),
                        ),
                        _MiniChip(
                          label: context.tr(
                            'শেষ তারিখ: ${card.dueDay} তারিখ',
                            'Due: Day ${card.dueDay}',
                          ),
                          highlight: summary.currentBilledDue > 0 && summary.daysUntilDue <= 5,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _MetricColumn(
                            label: context.tr('মোট বকেয়া', 'Outstanding'),
                            value: '৳${card.totalOutstanding.toStringAsFixed(0)}',
                            color: card.totalOutstanding > 0 ? AppColors.error : AppColors.primary,
                          ),
                        ),
                        Expanded(
                          child: _MetricColumn(
                            label: context.tr('বাকি লিমিট', 'Available'),
                            value: '৳${card.availableLimit.toStringAsFixed(0)}',
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: util,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(4),
                      color: utilColor,
                      backgroundColor: AppColors.surfaceVariant,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _MetricColumn(
                              label: context.tr('বর্তমান বিল বকেয়া', 'Billed Due'),
                              value: '৳${summary.currentBilledDue.toStringAsFixed(0)}',
                              color: summary.currentBilledDue > 0 ? AppColors.error : AppColors.textPrimary,
                            ),
                          ),
                          Expanded(
                            child: _MetricColumn(
                              label: context.tr('পরবর্তী বিল (Unbilled)', 'Next Unbilled'),
                              value: '৳${summary.nextCycleUnbilled.toStringAsFixed(0)}',
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.shopping_bag_outlined, size: 16),
                          label: Text(context.tr('কেনাকাটা', 'Purchase')),
                          onPressed: () => _openCardTxDialog(
                            context,
                            card: card,
                            type: CreditCardTxType.purchase,
                          ),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.atm_rounded, size: 16),
                          label: Text(context.tr('ক্যাশ অ্যাডভান্স', 'Cash Adv.')),
                          onPressed: () => _openCardTxDialog(
                            context,
                            card: card,
                            type: CreditCardTxType.cashAdvance,
                          ),
                        ),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.payments_outlined, size: 16),
                          label: Text(context.tr('বিল পরিশোধ', 'Pay Bill')),
                          onPressed: () => _openCardTxDialog(
                            context,
                            card: card,
                            type: CreditCardTxType.payment,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Yearly Reward Points vs Bank Charge section (Paribarik Khoroch)
                    Builder(
                      builder: (ctx) {
                        final ben = repo.cardBenefitSummary(card.id, year: DateTime.now().year);
                        return Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.indigo.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    ctx.tr('রিওয়ার্ড বনাম ব্যাংক চার্জ (${DateTime.now().year})', 'Rewards vs Charges (${DateTime.now().year})'),
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    '${ben.net >= 0 ? "+" : ""}৳${ben.net.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: ben.net >= 0 ? AppColors.primary : AppColors.error,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    avatar: const Icon(Icons.card_giftcard, size: 14, color: AppColors.primary),
                                    label: Text(
                                      ctx.tr('রিওয়ার্ড: ৳${ben.rewards.toStringAsFixed(0)} (+)', 'Reward: ৳${ben.rewards.toStringAsFixed(0)} (+)'),
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    onPressed: () => _openCardTxDialog(
                                      context,
                                      card: card,
                                      type: CreditCardTxType.reward,
                                    ),
                                  ),
                                  ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    avatar: const Icon(Icons.receipt_outlined, size: 14, color: AppColors.error),
                                    label: Text(
                                      ctx.tr('চার্জ: ৳${ben.charges.toStringAsFixed(0)} (+)', 'Charge: ৳${ben.charges.toStringAsFixed(0)} (+)'),
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    onPressed: () => _openCardTxDialog(
                                      context,
                                      card: card,
                                      type: CreditCardTxType.charge,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    if (summary.cardTransactions.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(
                          context.tr(
                            'স্টেটমেন্ট লেনদেন (${summary.cardTransactions.length})',
                            'Statement Transactions (${summary.cardTransactions.length})',
                          ),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        children: summary.cardTransactions.take(10).map((tx) {
                          final isPay = tx.type == CreditCardTxType.payment || tx.type == CreditCardTxType.reward;
                          final typeLabel = tx.type == CreditCardTxType.payment
                              ? context.tr('বিল পরিশোধ', 'Payment')
                              : tx.type == CreditCardTxType.cashAdvance
                                  ? context.tr('ক্যাশ অ্যাডভান্স', 'Cash Advance')
                                  : tx.type == CreditCardTxType.reward
                                      ? context.tr('রিওয়ার্ড পয়েন্ট', 'Reward')
                                      : tx.type == CreditCardTxType.charge
                                          ? context.tr('ব্যাংক চার্জ', 'Bank Charge')
                                          : context.tr('কেনাকাটা', 'Purchase');
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              isPay ? Icons.check_circle_outline : Icons.receipt_long_outlined,
                              color: isPay ? AppColors.primary : AppColors.error,
                              size: 18,
                            ),
                            title: Text(
                              tx.note.isNotEmpty ? '$typeLabel • ${tx.note}' : typeLabel,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${tx.date.day}/${tx.date.month}/${tx.date.year}',
                              style: AppTextStyles.bodySmall,
                            ),
                            trailing: Text(
                              '${isPay ? "-" : "+"}৳${tx.amount.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: isPay ? AppColors.primary : AppColors.error,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  final bool highlight;

  const _MiniChip({required this.label, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlight ? AppColors.error.withValues(alpha: 0.12) : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: highlight ? AppColors.error : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricColumn({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
