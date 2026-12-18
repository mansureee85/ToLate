import 'dart:async';
import 'package:flutter/foundation.dart';
import '../errors/error_mapper.dart';
import '../services/ai_config_service.dart';
import '../services/gemini_voice_service.dart';
import 'audio_recorder_adapter.dart';

/// Reactive coordinator connecting platform audio recording with Google Gemini Voice API.
class SpeechInputService extends ChangeNotifier {
  AiConfigService _aiConfig;
  final AudioRecorderAdapter _recorder;
  final GeminiVoiceService _geminiService;

  bool _isListening = false;
  bool _isProcessing = false;
  String _currentTranscript = '';
  String? _errorMessage;

  SpeechInputService({
    AiConfigService? aiConfig,
    AudioRecorderAdapter? recorder,
    GeminiVoiceService? geminiService,
  })  : _aiConfig = aiConfig ?? AiConfigService(),
        _recorder = recorder ?? getPlatformAudioRecorder(),
        _geminiService = geminiService ?? const GeminiVoiceService();

  void updateAiConfig(AiConfigService newConfig) {
    _aiConfig = newConfig;
  }

  bool get isListening => _isListening;
  bool get isProcessing => _isProcessing;
  bool get isVoiceEnabled => _aiConfig.isVoiceEnabled;
  bool get hasApiKey => _aiConfig.hasApiKey;
  String get currentTranscript => _currentTranscript;
  String? get errorMessage => _errorMessage;

  /// Begins capturing microphone audio via the platform adapter.
  Future<bool> beginCapture() async {
    _errorMessage = null;
    _currentTranscript = '';

    if (!_aiConfig.isVoiceEnabled) {
      _errorMessage = 'ভয়েস ইনপুট বর্তমানে বন্ধ রাখা হয়েছে।';
      notifyListeners();
      return false;
    }

    if (!_aiConfig.hasApiKey) {
      _errorMessage =
          'Gemini API Key এখনো যুক্ত করা হয়নি। অ্যাডমিন প্যানেলের "AI ও API সেটিংস" থেকে API Key যোগ করুন।';
      notifyListeners();
      return false;
    }

    try {
      await _recorder.startRecording();
      _isListening = true;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ErrorMapper.mapToMessage(e);
      _isListening = false;
      notifyListeners();
      return false;
    }
  }

  /// Stops capturing and sends recorded audio to Google Gemini for text transcription.
  Future<String?> finishAndTranscribe({String? fieldHint}) async {
    if (!_isListening) return null;

    _isListening = false;
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final clip = await _recorder.stopRecording();
      if (clip == null || clip.isEmpty) {
        _errorMessage = 'কোনো শব্দ রেকর্ড হয়নি। অনুগ্রহ করে আবার চেষ্টা করুন।';
        return null;
      }

      final text = await _geminiService.transcribeAudio(
        clip: clip,
        config: _aiConfig,
        fieldHint: fieldHint,
      );
      _currentTranscript = text;
      return text;
    } catch (e) {
      _errorMessage = ErrorMapper.mapToMessage(e);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// Stops capturing and uses Google Gemini to extract structured property search filters.
  Future<VoiceSearchExtraction?> finishAndExtractSearch() async {
    if (!_isListening) return null;

    _isListening = false;
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final clip = await _recorder.stopRecording();
      if (clip == null || clip.isEmpty) {
        _errorMessage = 'কোনো শব্দ রেকর্ড হয়নি। অনুগ্রহ করে আবার বলুন।';
        return null;
      }

      final extraction = await _geminiService.extractSmartSearch(
        clip: clip,
        config: _aiConfig,
      );
      _currentTranscript = extraction.transcript;
      return extraction;
    } catch (e) {
      _errorMessage = ErrorMapper.mapToMessage(e);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// Extracts structured search filters directly from typed or edited text.
  Future<VoiceSearchExtraction?> extractSearchFromText(String text) async {
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final extraction = await _geminiService.extractSmartSearchFromText(
        text: text,
        config: _aiConfig,
      );
      _currentTranscript = extraction.transcript;
      return extraction;
    } catch (e) {
      _errorMessage = ErrorMapper.mapToMessage(e);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// Cancels any active microphone capture without calling Gemini.
  Future<void> cancelCapture() async {
    _isListening = false;
    _isProcessing = false;
    await _recorder.cancelRecording();
    notifyListeners();
  }

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }
}
