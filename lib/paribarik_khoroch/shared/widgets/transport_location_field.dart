import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/finance_provider.dart';
import '../enums/transport_mode.dart';
import '../models/transport_route_model.dart';

class TransportLocationHelper {
  static const _locPrefix = 'loc:';
  static const _modePrefix = 'mode:';

  static List<String> savedLocations(FinanceProvider? finance) {
    if (finance == null) return const [];
    final set = <String>{};
    for (final raw in finance.settings.customItems) {
      if (raw.startsWith(_locPrefix)) {
        final v = raw.substring(_locPrefix.length).trim();
        if (v.isNotEmpty) set.add(v);
      }
    }
    for (final r in [...TransportRouteModel.defaultSavedRoutes, ...finance.transportRoutes]) {
      if (r.fromLocation.trim().isNotEmpty) set.add(r.fromLocation.trim());
      if (r.toLocation.trim().isNotEmpty) set.add(r.toLocation.trim());
      for (final stop in r.intermediateStops) {
        if (stop.trim().isNotEmpty) set.add(stop.trim());
      }
    }
    final routeRe = RegExp(r'^(?:[^(]+\()?\s*(.+?)\s*(?:➔|→|->)\s*(.+?)(?:\)|(?:\s*\([^)]+\)))?$');
    for (final tx in finance.getAllTransactions()) {
      final item = tx.item?.trim() ?? '';
      if (!item.contains('→') && !item.contains('➔') && !item.contains('->')) continue;
      final m = routeRe.firstMatch(item);
      if (m != null) {
        final a = m.group(1)?.trim() ?? '';
        final b = m.group(2)?.trim() ?? '';
        if (a.isNotEmpty && a.length <= 40) set.add(a);
        if (b.isNotEmpty && b.length <= 40) set.add(b);
      }
    }
    return set.toList();
  }

  static List<String> savedCustomModes(FinanceProvider? finance) {
    if (finance == null) return const [];
    final builtIn = TransportMode.values.map((m) => m.displayName.toLowerCase()).toSet();
    final out = <String>[];
    for (final raw in finance.settings.customItems) {
      if (raw.startsWith(_modePrefix)) {
        final v = raw.substring(_modePrefix.length).trim();
        if (v.isNotEmpty && !builtIn.contains(v.toLowerCase()) && !out.contains(v)) {
          out.add(v);
        }
      }
    }
    return out;
  }

  static Future<void> remember(
    FinanceProvider finance, {
    String? from,
    String? to,
    String? customMode,
  }) async {
    final list = List<String>.from(finance.settings.customItems);
    bool changed = false;
    void addKey(String prefix, String? val) {
      final clean = val?.trim() ?? '';
      if (clean.isEmpty) return;
      final key = '$prefix$clean';
      if (!list.contains(key)) {
        list.add(key);
        changed = true;
      }
    }

    addKey(_locPrefix, from);
    addKey(_locPrefix, to);
    addKey(_modePrefix, customMode);
    if (changed) {
      await finance.updateSettings(finance.settings.copyWith(customItems: list));
    }
  }

  static Future<void> rememberFromText(FinanceProvider finance, String raw) async {
    final m = RegExp(r'^(?:[^(]+\()?\s*(.+?)\s*(?:➔|→|->)\s*(.+?)(?:\)|(?:\s*\([^)]+\)))?$').firstMatch(raw.trim());
    if (m != null) {
      await remember(finance, from: m.group(1), to: m.group(2));
    }
  }
}

class TransportLocationField extends StatelessWidget {
  final TextEditingController controller;
  final String? labelText;
  final String? hintText;
  final InputDecoration? decoration;
  final ValueChanged<String>? onChanged;

  const TransportLocationField({
    super.key,
    required this.controller,
    this.labelText,
    this.hintText,
    this.decoration,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider?>();
    final locations = TransportLocationHelper.savedLocations(finance);

    final suffix = locations.isEmpty
        ? null
        : PopupMenuButton<String>(
            icon: const Icon(Icons.arrow_drop_down, size: 22),
            tooltip: 'আগের জায়গা বাছুন',
            padding: EdgeInsets.zero,
            onSelected: (val) {
              controller.text = val;
              onChanged?.call(val);
            },
            itemBuilder: (_) => locations
                .map((loc) => PopupMenuItem<String>(
                      value: loc,
                      child: Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 16, color: Colors.teal),
                          const SizedBox(width: 8),
                          Expanded(child: Text(loc, overflow: TextOverflow.ellipsis)),
                        ],
                      ),
                    ))
                .toList(),
          );

    final baseDeco = decoration ??
        InputDecoration(
          labelText: labelText,
          hintText: hintText,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          isDense: true,
        );

    return TextField(
      controller: controller,
      decoration: baseDeco.copyWith(suffixIcon: suffix),
      onChanged: onChanged,
    );
  }
}
