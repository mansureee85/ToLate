import 'package:flutter/material.dart';

class BrandColors {
  // 3.1 Primary Colors
  static const Color primary = Color(0xFF3F51B5); // Deep Indigo
  static const Color accent = Color(0xFFFFB300); // Bengali Gold

  // 3.2 Background & Surface
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFF8F9FB);
  static const Color divider = Color(0xFFE5E7EB);

  // 3.3 Text Colors
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textTertiary = Color(0xFF9CA3AF);

  // 3.4 Semantic Colors
  static const Color success = Color(0xFF16A34A);
  static const Color danger = Color(0xFFDC2626);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF0284C7);

  // 3.6 Dark Mode Colors (Future)
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkPrimary = Color(0xFF7986CB);
  static const Color darkText = Color(0xFFE5E5E5);

  // 3.5 Person Tag Colors
  static const Map<String, PersonColorPair> personTagColors = {
    'Sarmin Khatun': PersonColorPair(bg: Color(0xFFFCE4EC), text: Color(0xFFC2185B)),
    'Samia Rahman': PersonColorPair(bg: Color(0xFFEDE7F6), text: Color(0xFF512DA8)),
    'Saria Rahman': PersonColorPair(bg: Color(0xFFE8F5E9), text: Color(0xFF2E7D32)),
    'Mansur Rahman': PersonColorPair(bg: Color(0xFFE3F2FD), text: Color(0xFF1565C0)),
    'Mayaz Rahman': PersonColorPair(bg: Color(0xFFFFF3E0), text: Color(0xFFE65100)),
    'Majibur Rahman (Abba)': PersonColorPair(bg: Color(0xFFEFEBE9), text: Color(0xFF4E342E)),
    'Manjarul (Vatija)': PersonColorPair(bg: Color(0xFFE0F7FA), text: Color(0xFF00838F)),
    'Family': PersonColorPair(bg: Color(0xFFE0F2F1), text: Color(0xFF00695C)),
    'Office': PersonColorPair(bg: Color(0xFFECEFF1), text: Color(0xFF455A64)),
  };

  static PersonColorPair getPersonColor(String person) {
    if (person == 'Sharmin Khatun') return personTagColors['Sarmin Khatun']!;
    return personTagColors[person] ??
        const PersonColorPair(bg: Color(0xFFF1F5F9), text: Color(0xFF475569));
  }
}

class PersonColorPair {
  final Color bg;
  final Color text;

  const PersonColorPair({required this.bg, required this.text});
}

