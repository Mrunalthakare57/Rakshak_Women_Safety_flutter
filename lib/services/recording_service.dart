import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Recording service with Supabase Storage uploads (free 1GB).
class RecordingService extends ChangeNotifier {
  final FlutterSoundRecorder _audioRecorder = FlutterSoundRecorder();
  CameraController? _cameraController;
  final Battery _battery = Battery();

  bool _isRecording = false;
  Timer? _intervalTimer;
  final List<String> _uploadedUrls = [];
  String _recordingMode = 'audio';

  bool get isRecording => _isRecording;
  List<String> get uploadedUrls => List.unmodifiable(_uploadedUrls);
  String get recordingMode => _recordingMode;

  Future<void> initialize() async {
    await Permission.microphone.request();
    await Permission.camera.request();
    await _audioRecorder.openRecorder();
  }

  Future<String> _determineMode() async {
    try {
      final batteryLevel = await _battery.batteryLevel;
      _recordingMode = batteryLevel > 20 ? 'audio' : 'audio';
    } catch (_) {
      _recordingMode = 'audio';
    }
    notifyListeners();
    return _recordingMode;
  }

  Future<void> startRecording(String alertId) async {
    if (_isRecording) return;
    _isRecording = true;
    _uploadedUrls.clear();
    notifyListeners();

    final mode = await _determineMode();
    _recordLoop(alertId, mode);
  }

  Future<void> _recordLoop(String alertId, String mode) async {
    if (!_isRecording) return;

    try {
      await _recordAudioChunk(alertId);
    } catch (e) {
      debugPrint('Recording error: $e');
    }

    if (_isRecording) {
      _intervalTimer = Timer(const Duration(seconds: 2), () {
        _recordLoop(alertId, mode);
      });
    }
  }

  Future<void> _recordAudioChunk(String alertId) async {
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'sos_audio_$timestamp.aac';
    final path = '${dir.path}/$fileName';

    await _audioRecorder.startRecorder(toFile: path, codec: Codec.aacADTS);
    await Future.delayed(const Duration(seconds: 30));
    await _audioRecorder.stopRecorder();

    // Upload to Supabase Storage (free 1GB)
    try {
      final client = Supabase.instance.client;
      final storagePath = 'recordings/$alertId/$fileName';
      final file = File(path);

      await client.storage
          .from('sos-recordings')
          .upload(
            storagePath,
            file,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
          );

      final publicUrl = client.storage
          .from('sos-recordings')
          .getPublicUrl(storagePath);
      _uploadedUrls.add(publicUrl);
    } catch (e) {
      _uploadedUrls.add(path); // local fallback
      debugPrint('Upload error (saved locally): $e');
    }

    notifyListeners();
  }

  Future<void> stopRecording() async {
    _isRecording = false;
    _intervalTimer?.cancel();
    _intervalTimer = null;

    try {
      if (_audioRecorder.isRecording) {
        await _audioRecorder.stopRecorder();
      }
      if (_cameraController?.value.isRecordingVideo ?? false) {
        await _cameraController?.stopVideoRecording();
      }
      await _cameraController?.dispose();
      _cameraController = null;
    } catch (e) {
      debugPrint('Stop recording error: $e');
    }

    notifyListeners();
  }

  @override
  void dispose() {
    stopRecording();
    _audioRecorder.closeRecorder();
    super.dispose();
  }
}
