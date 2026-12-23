import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transport_mode.dart';
import '../../../../shared/utils/custom_dropdown_helper.dart';
import '../../../../shared/widgets/transport_location_field.dart';
import 'office_reimbursable_question_box.dart';

class VoiceTransportReviewCard extends StatelessWidget {
  final TextEditingController fareController;
  final TextEditingController fromController;
  final TextEditingController toController;
  final TextEditingController noteController;
  final TextEditingController? customModeController;
  final TextEditingController? customPurposeController;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;
  final TransportMode mode;
  final String? customModeLabel;
  final String purpose;
  final String forWhom;
  final List<String> memberOptions;
  final String paidBy;
  final List<String> accountOptions;
  final bool saveAsFavorite;
  final bool isReimbursable;
  final ValueChanged<TransportMode> onModeChanged;
  final ValueChanged<String?>? onCustomModeSelected;
  final ValueChanged<String> onPurposeChanged;
  final ValueChanged<String> onForWhomChanged;
  final ValueChanged<String> onPaidByChanged;
  final ValueChanged<bool> onFavoriteChanged;
  final ValueChanged<bool> onReimbursableChanged;

  const VoiceTransportReviewCard({
    super.key,
    required this.fareController,
    required this.fromController,
    required this.toController,
    required this.noteController,
    this.customModeController,
    this.customPurposeController,
    required this.selectedDate,
    required this.onDateChanged,
    required this.mode,
    this.customModeLabel,
    required this.purpose,
    required this.forWhom,
    required this.memberOptions,
    required this.paidBy,
    required this.accountOptions,
    required this.saveAsFavorite,
    required this.isReimbursable,
    required this.onModeChanged,
    this.onCustomModeSelected,
    required this.onPurposeChanged,
    required this.onForWhomChanged,
    required this.onPaidByChanged,
    required this.onFavoriteChanged,
    required this.onReimbursableChanged,
  });

  static const _purposes = ['Personal', 'Office', 'Family', 'Other'];

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider?>();
    final allowOffice = memberOptions.contains('Office');
    final basePurposes = allowOffice ? _purposes : _purposes.where((p) => p != 'Office').toList();
    final purposeList = CustomDropdownHelper.options(finance, 'tr_purpose:', basePurposes);
    final safePurpose = purposeList.contains(purpose) ? purpose : 'Personal';
    final safePaidBy = accountOptions.contains(paidBy) ? paidBy : accountOptions.first;
    final safeMemberOpts = {...memberOptions, if (forWhom.isNotEmpty) forWhom}.toList();
    final safeForWhom = safeMemberOpts.contains(forWhom) ? forWhom : safeMemberOpts.first;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: fareController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'ভাড়া (Fare ৳)',
                prefixText: '৳ ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) onDateChanged(picked);
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'তারিখ (Date)',
                  prefixIcon: Icon(Icons.calendar_today, size: 18),
                  border: OutlineInputBorder(),
                ),
                child: Text(
                  DateFormatter.formatShortDate(selectedDate),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TransportLocationField(
                    controller: fromController,
                    decoration: const InputDecoration(
                      labelText: 'কোথা থেকে',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(Icons.arrow_forward, size: 18, color: Colors.teal),
                ),
                Expanded(
                  child: TransportLocationField(
                    controller: toController,
                    decoration: const InputDecoration(
                      labelText: 'কোথায়',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Builder(builder: (ctx) {
              final finance = ctx.watch<FinanceProvider?>();
              final customModes = TransportLocationHelper.savedCustomModes(finance);
              final modeOptions = <String>[
                ...TransportMode.values.where((m) => m != TransportMode.other).map((m) => m.displayName),
                ...customModes,
                if (customModeLabel != null && customModeLabel!.isNotEmpty && !customModes.contains(customModeLabel))
                  customModeLabel!,
                'Other / অন্যান্য',
              ];
              final currentVal = (mode == TransportMode.other)
                  ? ((customModeLabel != null && customModeLabel!.isNotEmpty) ? customModeLabel! : 'Other / অন্যান্য')
                  : mode.displayName;
              final safeVal = modeOptions.contains(currentVal) ? currentVal : modeOptions.last;

              return Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: safeVal,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'যানবাহন (Transport Mode)',
                      border: OutlineInputBorder(),
                    ),
                    items: modeOptions
                        .map((m) => DropdownMenuItem(value: m, child: Text(m, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      if (val == 'Other / অন্যান্য') {
                        onCustomModeSelected?.call('');
                        onModeChanged(TransportMode.other);
                        return;
                      }
                      final builtIn = TransportMode.values.where((m) => m.displayName == val);
                      if (builtIn.isNotEmpty) {
                        onCustomModeSelected?.call(null);
                        onModeChanged(builtIn.first);
                      } else {
                        onCustomModeSelected?.call(val);
                        onModeChanged(TransportMode.other);
                      }
                    },
                  ),
                  if (safeVal == 'Other / অন্যান্য' && customModeController != null) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: customModeController,
                      decoration: const InputDecoration(
                        labelText: 'নতুন যানবাহনের নাম লিখুন (যেমন: নৌকা / বোট)',
                        prefixIcon: Icon(Icons.add_circle_outline, size: 19),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ],
                ],
              );
            }),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: safePurpose,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'উদ্দেশ্য',
                      border: OutlineInputBorder(),
                    ),
                    items: purposeList.map((p) => DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (val) {
                      if (val != null) onPurposeChanged(val);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: safeForWhom,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'কার জন্য',
                      border: OutlineInputBorder(),
                    ),
                    items: safeMemberOpts
                        .map((m) => DropdownMenuItem(value: m, child: Text(m, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) onForWhomChanged(val);
                    },
                  ),
                ),
              ],
            ),
            if (safePurpose == 'Other' && customPurposeController != null) ...[
              const SizedBox(height: 10),
              TextField(
                controller: customPurposeController,
                decoration: const InputDecoration(
                  labelText: 'নতুন উদ্দেশ্য লিখুন (পরবর্তীতে ড্রপডাউনে আসবে)',
                  prefixIcon: Icon(Icons.add_circle_outline, size: 19),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
            if (safePurpose == 'Office')
              OfficeReimbursableQuestionBox(
                isReimbursable: isReimbursable,
                onChanged: onReimbursableChanged,
              ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: safePaidBy,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'কোন অ্যাকাউন্ট থেকে (Paid From)',
                border: OutlineInputBorder(),
              ),
              items: accountOptions
                  .map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (val) {
                if (val != null) onPaidByChanged(val);
              },
            ),
            const SizedBox(height: 6),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('সাজেশনে সেভ করুন (Save as Favorite Route)'),
              value: saveAsFavorite,
              activeColor: Colors.teal,
              onChanged: (val) => onFavoriteChanged(val ?? false),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'নোট (Note — ঐচ্ছিক)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
