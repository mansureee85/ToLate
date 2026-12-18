import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import '../../core/errors/app_error.dart';
import '../../core/speech/audio_recorder_adapter.dart';

/// Web browser microphone recorder using MediaRecorder Blob capture.
class WebAudioRecorder implements AudioRecorderAdapter {
  AudioRecorder? _recorder;
  DateTime? _startedAt;
  String _activeMimeType = 'audio/webm';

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
        'ব্রাউজারে মাইক্রোফোন ব্যবহারের অনুমতি দেওয়া হয়নি। অ্যাড্রেস বার থেকে অনুমতি দিন।',
      );
    }

    final opusSupported = await rec.isEncoderSupported(AudioEncoder.opus);
    final encoder = opusSupported ? AudioEncoder.opus : AudioEncoder.wav;
    _activeMimeType = opusSupported ? 'audio/webm' : 'audio/wav';

    _startedAt = DateTime.now();
    await rec.start(
      RecordConfig(
        encoder: encoder,
        sampleRate: 16000,
        numChannels: 1,
        noiseSuppress: true,
        echoCancel: true,
      ),
      path: '',
    );
  }

  @override
  Future<RecordedAudioClip?> stopRecording() async {
    final rec = _recorder;
    if (rec == null) return null;

    final blobUrl = await rec.stop();
    final elapsed = _startedAt != null
        ? DateTime.now().difference(_startedAt!)
        : Duration.zero;
    _startedAt = null;

    if (blobUrl == null || blobUrl.isEmpty) return null;

    final bytes = await http.readBytes(Uri.parse(blobUrl));
    if (bytes.isEmpty) return null;

    return RecordedAudioClip(
      bytes: bytes,
      mimeType: _activeMimeType,
      duration: elapsed,
    );
  }

  @override
  Future<void> cancelRecording() async {
    _startedAt = null;
    await _recorder?.cancel();
  }

  @override
  Future<void> dispose() async {
    _startedAt = null;
    await _recorder?.dispose();
    _recorder = null;
  }
}
