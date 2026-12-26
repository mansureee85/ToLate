import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Native Android Phone Ringer & Mosque Auto-Silent bridge.
/// Uses Android AudioManager + NotificationManager (Do Not Disturb access)
/// to switch cleanly between silent, vibrate, and normal ring modes.
class PhoneRingerService {
  static const MethodChannel _channel =
      MethodChannel('com.tolate.marketplace.tolate/ringer');

  static Future<bool> hasDndPermission() async {
    if (kIsWeb) return false;
    try {
      final res = await _channel.invokeMethod<bool>('hasDndPermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openDndSettings() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod('openDndSettings');
    } catch (_) {}
  }

  static Future<String> getRingerMode() async {
    if (kIsWeb) return 'normal';
    try {
      final res = await _channel.invokeMethod<String>('getRingerMode');
      return res ?? 'normal';
    } catch (_) {
      return 'normal';
    }
  }

  /// Sets ringer mode to `'silent'`, `'vibrate'`, or `'normal'`.
  /// Returns the actual applied mode (or `'vibrate_fallback'` if DND wasn't granted).
  static Future<String?> setRingerMode(String mode) async {
    if (kIsWeb) return null;
    try {
      return await _channel.invokeMethod<String>('setRingerMode', {'mode': mode});
    } catch (e) {
      debugPrint('[PhoneRingerService] setRingerMode error: $e');
      return null;
    }
  }
}
