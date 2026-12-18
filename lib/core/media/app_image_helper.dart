import 'dart:convert';
import 'package:flutter/material.dart';

/// Universal image provider helper supporting both remote HTTP(S) URLs
/// and persisted base64 `data:image/...;base64,...` URIs across Android, iOS, and Web.
class AppImageHelper {
  static ImageProvider? provider(String? source) {
    if (source == null || source.trim().isEmpty) return null;
    final trimmed = source.trim();
    if (trimmed.startsWith('data:image/')) {
      final commaIdx = trimmed.indexOf(',');
      if (commaIdx == -1) return null;
      try {
        final bytes = base64Decode(trimmed.substring(commaIdx + 1));
        return MemoryImage(bytes);
      } catch (_) {
        return null;
      }
    }
    return NetworkImage(trimmed);
  }
}
