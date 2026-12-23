import 'package:flutter/material.dart';

class ColorHexConverter {
  static Color fromHex(String? hexString, {Color fallback = const Color(0xFF3F51B5)}) {
    if (hexString == null || hexString.trim().isEmpty) return fallback;

    var hex = hexString.trim().replaceAll('#', '');
    if (hex.length == 6) {
      hex = 'FF$hex';
    }
    if (hex.length != 8) return fallback;

    try {
      return Color(int.parse(hex, radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  static String toHex(Color color, {bool leadingHashSign = true}) {
    final hex = '${color.alpha.toRadixString(16).padLeft(2, '0')}'
        '${color.red.toRadixString(16).padLeft(2, '0')}'
        '${color.green.toRadixString(16).padLeft(2, '0')}'
        '${color.blue.toRadixString(16).padLeft(2, '0')}';

    final rgbHex = hex.substring(2).toUpperCase();
    return leadingHashSign ? '#$rgbHex' : rgbHex;
  }
}

