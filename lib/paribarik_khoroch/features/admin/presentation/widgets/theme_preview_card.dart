import 'package:flutter/material.dart';
import '../utils/color_hex_converter.dart';

class ThemePreviewCard extends StatelessWidget {
  final String primaryHex;
  final String accentHex;
  final String successHex;
  final String dangerHex;

  const ThemePreviewCard({
    super.key,
    required this.primaryHex,
    required this.accentHex,
    required this.successHex,
    required this.dangerHex,
  });

  @override
  Widget build(BuildContext context) {
    final primary = ColorHexConverter.fromHex(primaryHex);
    final accent = ColorHexConverter.fromHex(accentHex);
    final success = ColorHexConverter.fromHex(successHex);
    final danger = ColorHexConverter.fromHex(dangerHex);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          // Simulated App Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: primary,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Preview App Bar',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Icon(Icons.star, color: accent, size: 18),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Chip(
                  label: const Text('Income +', style: TextStyle(color: Colors.white, fontSize: 11)),
                  backgroundColor: success,
                  padding: EdgeInsets.zero,
                ),
                Chip(
                  label: const Text('Expense -', style: TextStyle(color: Colors.white, fontSize: 11)),
                  backgroundColor: danger,
                  padding: EdgeInsets.zero,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Button', style: TextStyle(color: Colors.white, fontSize: 11)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

