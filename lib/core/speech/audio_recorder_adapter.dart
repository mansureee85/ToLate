import 'package:flutter/foundation.dart';
import '../../platform/android/android_audio_recorder.dart';
import '../../platform/ios/ios_audio_recorder.dart';
import '../../platform/web/web_audio_recorder.dart';

/// Recorded in-memory audio payload ready for Gemini multimodal transcription.
class RecordedAudioClip {
  final Uint8List bytes;
  final String mimeType;
  final Duration duration;

  const RecordedAudioClip({
    required this.bytes,
    required this.mimeType,
    required this.duration,
  });

  bool get isEmpty => bytes.isEmpty;
}

/// Platform-agnostic microphone recording interface.
abstract class AudioRecorderAdapter {
  Future<bool> hasPermission();
  Future<void> startRecording();
  Future<RecordedAudioClip?> stopRecording();
  Future<void> cancelRecording();
  Future<void> dispose();
}

/// Resolves the appropriate platform audio recorder (Web, Android, iOS).
AudioRecorderAdapter getPlatformAudioRecorder() {
  if (kIsWeb) {
    return WebAudioRecorder();
  }
  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS:
    case TargetPlatform.macOS:
      return IosAudioRecorder();
    case TargetPlatform.android:
    default:
      return AndroidAudioRecorder();
  }
}
