
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';

class VoiceRecordService {
  final AudioRecorder _recorder = AudioRecorder();

  bool _isRecording = false;

  bool get isRecording => _isRecording;

  Future<String?> startRecording() async {
    final permitted = await _recorder.hasPermission();

    if (!permitted) {
      throw Exception('اجازه دسترسی به میکروفون داده نشد');
    }

    final directory = await getTemporaryDirectory();

    final filePath =
        '${directory.path}/nedali_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
      ),
      path: filePath,
    );

    _isRecording = true;
    return filePath;
  }

  Future<String?> stopRecording() async {
    if (!_isRecording) return null;

    final path = await _recorder.stop();
    _isRecording = false;

    return path;
  }

  Future<void> dispose() async {
    if (_isRecording) {
      await _recorder.stop();
      _isRecording = false;
    }

    await _recorder.dispose();
  }
}
