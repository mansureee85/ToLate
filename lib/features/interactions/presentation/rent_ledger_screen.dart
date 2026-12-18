import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/validation/money_validator.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../data/models/rent_payment_model.dart';
import '../../../data/models/tenancy_connection_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/rent_ledger_repository.dart';
import '../../../data/repositories/tenancy_repository.dart';

/// Monthly Rent Tracker & Digital Receipt Screen for Verified Tenants & Landlords.
class RentLedgerScreen extends StatelessWidget {
  const RentLedgerScreen({super.key});

  void _openAddRecordDialog(
    BuildContext context,
    List<TenancyConnectionModel> activeConnections,
  ) {
    TenancyConnectionModel selected = activeConnections.first;
    final monthCtrl = TextEditingController(
      text: '${DateTime.now().month}/${DateTime.now().year}',
    );
    final amountCtrl = TextEditingController();
    bool isPaid = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(ctx.tr('মাসিক ভাড়ার হিসাব যুক্ত করুন', 'Add Monthly Rent Record')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppLabeledField(
                  label: ctx.tr('বাসা / ভাড়াটিয়া', 'Home / Tenant'),
                  child: DropdownButtonFormField<TenancyConnectionModel>(
                    value: selected,
                    isExpanded: true,
                    decoration: AppLabeledField.decoration(),
                    items: activeConnections
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(
                              '${c.listingTitle} (${c.tenantName})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selected = v);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: ctx.tr('মাস (যেমন: জানুয়ারি ২০২৬)', 'Month (e.g. Jan 2026)'),
                  child: TextField(
                    controller: monthCtrl,
                    decoration: AppLabeledField.decoration(hint: ctx.tr('জানুয়ারি ২০২৬', 'January 2026')),
                  ),
                ),
                const SizedBox(height: 12),
                AppLabeledField(
                  label: ctx.tr('ভাড়ার পরিমাণ (টাকা)', 'Rent Amount (BDT)'),
                  child: TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: ১৫০০০', 'e.g. 15000')),
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isPaid,
                  activeColor: AppColors.primary,
                  title: Text(ctx.tr('পরিশোধিত', 'Paid'), style: const TextStyle(fontSize: 13.5)),
                  onChanged: (v) => setDialogState(() => isPaid = v ?? true),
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
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amount <= 0 || monthCtrl.text.trim().isEmpty) return;
                await context.read<RentLedgerRepository>().addMonthlyRecord(
                      connectionId: selected.id,
                      listingId: selected.listingId,
                      listingTitle: selected.listingTitle,
                      ownerUserId: selected.ownerUserId,
                      ownerName: selected.ownerName,
                      tenantUserId: selected.tenantUserId,
                      tenantName: selected.tenantName,
                      monthLabel: monthCtrl.text.trim(),
                      amount: amount,
                      isPaid: isPaid,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(ctx.tr('সংরক্ষণ', 'Save')),
            ),
          ],
        ),
      ),
    );
  }

  void _showDigitalReceipt(BuildContext context, RentPaymentModel record) {
    final isEn = context.isEnglishRead;
    final receiptText = isEn
        ? 'ToLate Digital Rent Receipt\n'
            'Receipt No: ${record.receiptNumber}\n'
            'Property: ${record.listingTitle}\n'
            'Owner: ${record.ownerName}\n'
            'Tenant: ${record.tenantName}\n'
            'Month: ${record.monthLabel}\n'
            'Amount: ${MoneyValidator.formatBdt(record.amount)}\n'
            'Status: ${record.isPaid ? "Paid" : "Due"}'
        : 'ToLate ডিজিটাল ভাড়ার রসিদ\n'
            'রসিদ নং: ${record.receiptNumber}\n'
            'প্রপার্টি: ${record.listingTitle}\n'
            'মালিক: ${record.ownerName}\n'
            'ভাড়াটিয়া: ${record.tenantName}\n'
            'মাস: ${record.monthLabel}\n'
            'পরিমাণ: ${MoneyValidator.formatBdt(record.amount)}\n'
            'অবস্থা: ${record.isPaid ? "পরিশোধিত" : "বকেয়া"}';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.receipt_long_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(ctx.tr('ডিজিটাল ভাড়ার রসিদ', 'Digital Rent Receipt')),
          ],
        ),
        content: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(receiptText, style: AppTextStyles.bodyMedium.copyWith(height: 1.5)),
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: Text(ctx.tr('কপি করুন', 'Copy')),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: receiptText));
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.trRead('ডিজিটাল রসিদ কপি করা হয়েছে!', 'Digital receipt copied!')),
                  ),
                );
              }
            },
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('বন্ধ করুন', 'Close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthRepository>().currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('মাসিক ভাড়া ও রসিদ', 'Monthly Rent & Receipts'))),
        body: AppEmptyState(
          icon: Icons.lock_outline,
          title: context.tr('লগইন প্রয়োজন', 'Login Required'),
          message: context.tr(
            'মাসিক ভাড়া ও ডিজিটাল রসিদ দেখতে লগইন করুন।',
            'Please log in to view monthly rent records and digital receipts.',
          ),
        ),
      );
    }

    final ledgerRepo = context.watch<RentLedgerRepository>();
    final tenancyRepo = context.watch<TenancyRepository>();
    final records = ledgerRepo.getRecordsForUser(user.id);
    final activeConnections = tenancyRepo
        .getConnectionsForUser(user.id)
        .where((c) => c.canWriteReview)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('মাসিক ভাড়া ও ডিজিটাল রসিদ', 'Monthly Rent & Digital Receipts'))),
      floatingActionButton: activeConnections.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: () => _openAddRecordDialog(context, activeConnections),
              icon: const Icon(Icons.add),
              label: Text(context.tr('ভাড়া যুক্ত করুন', 'Add Rent')),
            )
          : null,
      body: records.isEmpty
          ? AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: context.tr('কোনো ভাড়ার হিসাব নেই', 'No Rent Records Yet'),
              message: activeConnections.isEmpty
                  ? context.tr(
                      'যাচাইকৃত ভাড়াটিয়া হিসেবে যুক্ত হলে এখানে মাসিক ভাড়ার হিসাব ও ডিজিটাল রসিদ রাখতে পারবেন।',
                      'Once connected as a verified tenant, you can track monthly rent and digital receipts here.',
                    )
                  : context.tr(
                      'নিচের "ভাড়া যুক্ত করুন" বাটন চেপে প্রথম মাসের ভাড়া ও ডিজিটাল রসিদ তৈরি করুন।',
                      'Tap "Add Rent" below to record your first monthly rent and generate a digital receipt.',
                    ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: records.length,
              itemBuilder: (context, index) {
                final r = records[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${r.monthLabel} — ${r.listingTitle}',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: r.isPaid ? AppColors.primaryLight : Colors.red.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                r.isPaid
                                    ? context.tr('পরিশোধিত', 'Paid')
                                    : context.tr('বকেয়া', 'Due'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: r.isPaid ? AppColors.primary : Colors.red.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          MoneyValidator.formatBdt(r.amount),
                          style: AppTextStyles.price,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.tr(
                            'ভাড়াটিয়া: ${r.tenantName} • মালিক: ${r.ownerName}',
                            'Tenant: ${r.tenantName} • Owner: ${r.ownerName}',
                          ),
                          style: AppTextStyles.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            OutlinedButton.icon(
                              icon: const Icon(Icons.receipt_outlined, size: 16),
                              label: Text(context.tr('রসিদ দেখুন', 'View Receipt')),
                              onPressed: () => _showDigitalReceipt(context, r),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () => ledgerRepo.togglePaidStatus(r.id),
                              child: Text(
                                r.isPaid
                                    ? context.tr('বকেয়া করুন', 'Mark Due')
                                    : context.tr('পরিশোধিত করুন', 'Mark Paid'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
