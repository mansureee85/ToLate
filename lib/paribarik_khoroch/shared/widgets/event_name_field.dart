import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../features/events/domain/event_expense_calculator.dart';
import '../controllers/finance_provider.dart';

class EventNameHelper {
  static const _eventPrefix = 'event:';

  static List<String> savedEvents(FinanceProvider? finance) {
    if (finance == null) return const [];
    final set = <String>{};
    // First include all events used in transactions (most recent first)
    for (final ev in EventExpenseCalculator.distinctEventNames(finance.getAllTransactions())) {
      if (ev.trim().isNotEmpty) set.add(ev.trim());
    }
    // Also include explicitly saved event names in settings
    for (final raw in finance.settings.customItems) {
      if (raw.startsWith(_eventPrefix)) {
        final v = raw.substring(_eventPrefix.length).trim();
        if (v.isNotEmpty) set.add(v);
      }
    }
    return set.toList();
  }

  static Future<void> remember(FinanceProvider finance, String? rawEvent) async {
    final clean = rawEvent?.trim() ?? '';
    if (clean.isEmpty) return;
    final key = '$_eventPrefix$clean';
    if (!finance.settings.customItems.contains(key)) {
      final list = List<String>.from(finance.settings.customItems)..add(key);
      await finance.updateSettings(finance.settings.copyWith(customItems: list));
    }
  }
}

/// Reusable Event Name TextField with a dropdown of all previously saved events.
class EventNameField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final String hintText;
  final ValueChanged<String>? onChanged;

  const EventNameField({
    super.key,
    required this.controller,
    this.labelText = 'ইভেন্ট / উপলক্ষ (ঐচ্ছিক)',
    this.hintText = 'যেমন: ডিপপ্রকৌশল ঢাকা সফর, মেজো মামির মৃত্যু',
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider?>();
    final events = EventNameHelper.savedEvents(finance);

    final suffix = events.isEmpty
        ? null
        : PopupMenuButton<String>(
            icon: const Icon(Icons.arrow_drop_down, size: 24),
            tooltip: 'আগের ইভেন্ট বাছুন',
            padding: EdgeInsets.zero,
            onSelected: (val) {
              controller.text = val;
              onChanged?.call(val);
            },
            itemBuilder: (_) => events
                .map(
                  (ev) => PopupMenuItem<String>(
                    value: ev,
                    child: Row(
                      children: [
                        const Icon(Icons.event_note, size: 16, color: Colors.indigo),
                        const SizedBox(width: 8),
                        Expanded(child: Text(ev, overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ),
                )
                .toList(),
          );

    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        prefixIcon: const Icon(Icons.event_note, size: 18),
        suffixIcon: suffix,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      onChanged: onChanged,
    );
  }
}
