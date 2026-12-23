import 'package:flutter/material.dart';

class CropVisuals {
  static const List<List<Color>> _fallbackPalettes = [
    [Color(0xFF2E7D32), Color(0xFF1B5E20)],
    [Color(0xFF00897B), Color(0xFF004D40)],
    [Color(0xFF0277BD), Color(0xFF01579B)],
    [Color(0xFF558B2F), Color(0xFF33691E)],
  ];

  static ({String emoji, List<Color> gradient}) forCrop(String cropName) {
    final l = cropName.toLowerCase().trim();
    if (l.contains('আলু') || l.contains('potato')) {
      return (emoji: '🥔', gradient: const [Color(0xFF9C786C), Color(0xFF5D4037)]);
    }
    if (l.contains('পেঁয়াজ') || l.contains('পেঁয়াজ') || l.contains('পিয়াজ') || l.contains('onion')) {
      return (emoji: '🧅', gradient: const [Color(0xFF9C27B0), Color(0xFF5E1175)]);
    }
    if (l.contains('রসুন') || l.contains('garlic')) {
      return (emoji: '🧄', gradient: const [Color(0xFF78909C), Color(0xFF455A64)]);
    }
    if (l.contains('আদা') || l.contains('ginger')) {
      return (emoji: '🫚', gradient: const [Color(0xFFD89614), Color(0xFF8C5300)]);
    }
    if (l.contains('গাজর') || l.contains('carrot')) {
      return (emoji: '🥕', gradient: const [Color(0xFFF57C00), Color(0xFFBF360C)]);
    }
    if (l.contains('বিট') || l.contains('beet')) {
      return (emoji: '🍠', gradient: const [Color(0xFFAD1457), Color(0xFF6A0032)]);
    }
    if (l.contains('টমেটো') || l.contains('tomato')) {
      return (emoji: '🍅', gradient: const [Color(0xFFE53935), Color(0xFF8E0000)]);
    }
    if (l.contains('মরিচ') || l.contains('chili')) {
      return (emoji: '🌶️', gradient: const [Color(0xFFC62828), Color(0xFF7F0000)]);
    }
    if (l.contains('বেগুন') || l.contains('brinjal') || l.contains('eggplant')) {
      return (emoji: '🍆', gradient: const [Color(0xFF5E35B1), Color(0xFF311B92)]);
    }
    if (l.contains('কুমড়া') || l.contains('কুমড়া') || l.contains('pumpkin')) {
      return (emoji: '🎃', gradient: const [Color(0xFFEF6C00), Color(0xFFB53D00)]);
    }
    if (l.contains('শসা') || l.contains('cucumber')) {
      return (emoji: '🥒', gradient: const [Color(0xFF43A047), Color(0xFF1B5E20)]);
    }
    if (l.contains('ফুলকপি') || l.contains('বাঁধাকপি') || l.contains('cabbage')) {
      return (emoji: '🥦', gradient: const [Color(0xFF00897B), Color(0xFF004D40)]);
    }
    if (l.contains('ধনে') || l.contains('ধনিয়া') || l.contains('ধনিয়া') || l.contains('coriander')) {
      return (emoji: '🌿', gradient: const [Color(0xFF2E7D32), Color(0xFF1B5E20)]);
    }
    if (l.contains('পালং') || l.contains('শাক') || l.contains('spinach')) {
      return (emoji: '🥬', gradient: const [Color(0xFF388E3C), Color(0xFF1B5E20)]);
    }
    if (l.contains('মুলা') || l.contains('মূলা') || l.contains('radish')) {
      return (emoji: '🫜', gradient: const [Color(0xFF8D6E63), Color(0xFF4E342E)]);
    }
    final idx = cropName.hashCode.abs() % _fallbackPalettes.length;
    return (emoji: '🌱', gradient: _fallbackPalettes[idx]);
  }
}
