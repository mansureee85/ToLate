import 'package:flutter/material.dart';

class PersonColorConfig {
  final Color background;
  final Color text;

  const PersonColorConfig({required this.background, required this.text});
}

class ExpenseColorMapper {
  static const Map<String, PersonColorConfig> _personColors = {
    'Sarmin Khatun': PersonColorConfig(
      background: Color(0xFFFCE4EC),
      text: Color(0xFFC2185B),
    ),
    'Samia Rahman': PersonColorConfig(
      background: Color(0xFFEDE7F6),
      text: Color(0xFF512DA8),
    ),
    'Saria Rahman': PersonColorConfig(
      background: Color(0xFFE8F5E9),
      text: Color(0xFF2E7D32),
    ),
    'Mansur Rahman': PersonColorConfig(
      background: Color(0xFFE3F2FD),
      text: Color(0xFF1565C0),
    ),
    'Mayaz Rahman': PersonColorConfig(
      background: Color(0xFFFFF3E0),
      text: Color(0xFFE65100),
    ),
    'Majibur Rahman (Abba)': PersonColorConfig(
      background: Color(0xFFEFEBE9),
      text: Color(0xFF4E342E),
    ),
    'Manjarul (Vatija)': PersonColorConfig(
      background: Color(0xFFE0F7FA),
      text: Color(0xFF00838F),
    ),
    'Family': PersonColorConfig(
      background: Color(0xFFE0F2F1),
      text: Color(0xFF00695C),
    ),
    'Office': PersonColorConfig(
      background: Color(0xFFECEFF1),
      text: Color(0xFF455A64),
    ),
  };

  static PersonColorConfig getPersonColor(String? name) {
    if (name == null || name.trim().isEmpty) {
      return _personColors['Family']!;
    }

    final trimmed = name.trim();
    if (trimmed == 'Sharmin Khatun') {
      return _personColors['Sarmin Khatun']!;
    }
    if (_personColors.containsKey(trimmed)) {
      return _personColors[trimmed]!;
    }

    final lower = trimmed.toLowerCase();
    for (final entry in _personColors.entries) {
      if (lower.contains(entry.key.toLowerCase())) {
        return entry.value;
      }
    }

    return const PersonColorConfig(
      background: Color(0xFFF5F5F5),
      text: Color(0xFF616161),
    );
  }
}

