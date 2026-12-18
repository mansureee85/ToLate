import 'dart:async';
import 'dart:typed_data';
import 'package:record/record.dart';
import '../../core/errors/app_error.dart';
import '../../core/speech/audio_recorder_adapter.dart';
import '../../core/speech/wav_encoder_helper.dart';

/// Android native PCM-16 stream microphone recorder producing clean 16kHz mono WAV clips.
class AndroidAudioRecorder implements AudioRecorderAdapter {
  static const int _sampleRate = 16000;
  static const int _numChannels = 1;

  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _streamSub;
  final BytesBuilder _pcmBuffer = BytesBuilder(copy: false);
  DateTime? _startedAt;

  AudioRecorder _ensureRecorder() => _recorder ??= AudioRecorder();

  @override
  Future<bool> hasPermission() async {
    return _ensureRecorder().hasPermission();
  }

  @override
  Future<void> startRecording() async {
    final rec = _ensureRecorder();
    final granted = await rec.hasPermission();
    if (!granted) {
      throw const PermissionDeniedError(
        'মাইক্রোফোন ব্যবহারের অনুমতি পাওয়া যায়নি। ফোনের সেটিংস থেকে মাইক্রোফোন অনুমতি দিন।',
      );
    }

    _pcmBuffer.clear();
    await _streamSub?.cancel();

    final stream = await rec.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: _sampleRate,
        numChannels: _numChannels,
        noiseSuppress: true,
        echoCancel: true,
        autoGain: true,
      ),
    );

    _startedAt = DateTime.now();
    _streamSub = stream.listen((chunk) {
      _pcmBuffer.add(chunk);
    });
  }

  @override
  Future<RecordedAudioClip?> stopRecording() async {
    final rec = _recorder;
    if (rec == null) return null;

    await rec.stop();
    await _streamSub?.cancel();
    _streamSub = null;

    final elapsed = _startedAt != null
        ? DateTime.now().difference(_startedAt!)
        : Duration.zero;
    _startedAt = null;

    final pcmBytes = _pcmBuffer.takeBytes();
    if (pcmBytes.isEmpty) return null;

    final wavBytes = WavEncoderHelper.wrapPcm16AsWav(
      pcmBytes,
      sampleRate: _sampleRate,
      numChannels: _numChannels,
    );

    return RecordedAudioClip(
      bytes: wavBytes,
      mimeType: 'audio/wav',
      duration: elapsed,
    );
  }

  @override
  Future<void> cancelRecording() async {
    _startedAt = null;
    await _streamSub?.cancel();
    _streamSub = null;
    _pcmBuffer.clear();
    await _recorder?.cancel();
  }

  @override
  Future<void> dispose() async {
    _startedAt = null;
    await _streamSub?.cancel();
    _streamSub = null;
    _pcmBuffer.clear();
    await _recorder?.dispose();
    _recorder = null;
  }
}
