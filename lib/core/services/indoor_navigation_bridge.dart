import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Lightweight native bridge for Bangla Text-to-Speech (bn-BD) and
/// real-time walking step detection during Hospital Indoor Navigation.
class IndoorNavigationBridge {
  static const MethodChannel _navChannel =
      MethodChannel('com.tolate.marketplace.tolate/indoor_nav');
  static const EventChannel _stepsChannel =
      EventChannel('com.tolate.marketplace.tolate/indoor_steps');
  static const EventChannel _headingChannel =
      EventChannel('com.tolate.marketplace.tolate/indoor_heading');

  static Future<void> speakBangla(String text) async {
    if (kIsWeb || text.trim().isEmpty) return;
    try {
      await _navChannel.invokeMethod('speak', {'text': text.trim()});
    } catch (_) {}
  }

  static Future<void> stopSpeaking() async {
    if (kIsWeb) return;
    try {
      await _navChannel.invokeMethod('stopSpeak');
    } catch (_) {}
  }

  static Stream<int> stepStream() {
    if (kIsWeb) return const Stream.empty();
    try {
      return _stepsChannel
          .receiveBroadcastStream()
          .map((e) => (e as num?)?.toInt() ?? 1);
    } catch (_) {
      return const Stream.empty();
    }
  }

  static Stream<double> headingStream() {
    if (kIsWeb) return const Stream.empty();
    try {
      return _headingChannel
          .receiveBroadcastStream()
          .map((e) => (e as num?)?.toDouble() ?? 0.0);
    } catch (_) {
      return const Stream.empty();
    }
  }
}
