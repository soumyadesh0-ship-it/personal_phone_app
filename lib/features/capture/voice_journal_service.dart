import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class VoiceJournalService {
  static const _channel = MethodChannel('personal_phone_app/voice_journal');
  Future<bool> requestMicrophone() async =>
      await _channel.invokeMethod<bool>('requestMicrophone') ?? false;
  Future<String> newRecordingPath() async {
    final directory = await getApplicationDocumentsDirectory();
    return p.join(directory.path, 'voice', '${const Uuid().v4()}.m4a');
  }

  Future<bool> start(String path) async =>
      await _channel.invokeMethod<bool>('startRecording', {'path': path}) ??
      false;
  Future<void> pause() => _channel.invokeMethod<void>('pauseRecording');
  Future<void> resume() => _channel.invokeMethod<void>('resumeRecording');
  Future<String?> stop() => _channel.invokeMethod<String>('stopRecording');
  Future<void> play(String path) =>
      _channel.invokeMethod<void>('playRecording', {'path': path});
  Future<Duration> duration(String path) async => Duration(
    milliseconds:
        await _channel.invokeMethod<int>('recordingDuration', {'path': path}) ??
        0,
  );
  Future<String?> rename(String path, String name) => _channel
      .invokeMethod<String>('renameRecording', {'path': path, 'name': name});
  Future<String?> encrypt(String path) {
    if (path.endsWith('.enc')) return Future<String?>.value(path);
    return _channel.invokeMethod<String>('encryptRecording', {'path': path});
  }

  Future<bool> deleteFile(String path) async =>
      await _channel.invokeMethod<bool>('deleteRecordingFile', {
        'path': path,
      }) ??
      false;
  Future<void> stopPlayback() => _channel.invokeMethod<void>('stopPlayback');
  Future<void> pausePlayback() => _channel.invokeMethod<void>('pausePlayback');
  Future<void> resumePlayback() =>
      _channel.invokeMethod<void>('resumePlayback');
  void listenForTranscript(
    void Function(String) onTranscript, {
    void Function(String)? onStatus,
  }) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'transcript' && call.arguments is String) {
        onTranscript(call.arguments as String);
      } else if (call.method == 'transcriptionStatus' &&
          call.arguments is String) {
        onStatus?.call(call.arguments as String);
      }
    });
  }

  void stopListeningForTranscript() => _channel.setMethodCallHandler(null);
}
