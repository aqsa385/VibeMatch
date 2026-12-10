import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'preview_sercvies.dart';

class SongPlayer extends ChangeNotifier {
  SongPlayer._() {
    _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) {
        currentId = null;
        _player.stop();
      }
      notifyListeners();
    });
  }
  static final SongPlayer instance = SongPlayer._();

  final AudioPlayer _player = AudioPlayer();
  String? currentId;     // jis song par abhi kaam ho raha hai
  bool loading = false;
  String? error;

  bool isPlaying(String id) => currentId == id && _player.playing;

  Future<void> toggle({
    required String id,
    required String title,
    required String artist,
    String? previewUrl,          // agar database mein link ho to wo, warna iTunes se dhoondo
  }) async {
    if (currentId == id) {       // wohi song: play/pause
      _player.playing ? await _player.pause() : _player.play();
      notifyListeners();
      return;
    }
    loading = true; error = null; currentId = id; notifyListeners();
    try {
      final url = previewUrl ?? (await PreviewService.find(title, artist))?.audioUrl;
      if (url == null) {
        error = 'Is song ka preview nahi mila';
        currentId = null;
        return;
      }
      await _player.setUrl(url);   // pichla song khud ruk jata hai
      loading = false; notifyListeners();
      _player.play();              // await nahi: ye gaane ke khatam hone tak chalta rehta hai
    } catch (e) {
      error = 'Network Problem...';
      currentId = null;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    await _player.stop();
    currentId = null;
    notifyListeners();
  }
}