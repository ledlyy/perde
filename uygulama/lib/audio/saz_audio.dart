import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

import '../model/notation.dart';
import 'pluck_synth.dart';

/// Ezgiyi WAV'a çevirip çalar; editördeki tek notaları da çalar.
class SazAudio {
  final AudioPlayer _main = AudioPlayer(playerId: 'ezgi');
  final List<AudioPlayer> _taps = List.generate(4, (i) => AudioPlayer(playerId: 'perde$i'));
  int _tapIdx = 0;
  final Map<String, String> _tapFiles = {};
  bool _configured = false;

  Future<void> _configure() async {
    if (_configured) return;
    _configured = true;
    // iPhone sessiz modda da çalsın: playback kategorisi.
    await AudioPlayer.global.setAudioContext(AudioContextConfig(respectSilence: false).build());
    await _main.setReleaseMode(ReleaseMode.stop);
    for (final p in _taps) {
      await p.setReleaseMode(ReleaseMode.stop);
    }
  }

  Future<Directory> _dir() async {
    final d = Directory('${(await getTemporaryDirectory()).path}/ses');
    await d.create(recursive: true);
    return d;
  }

  /// Ezgiyi hazırlar ve dosya yolunu döndürür (ayrı isolate'te).
  Future<String> prepare(ParsedMelody melody, double eighthSeconds, bool drone) async {
    await _configure();
    final bytes = await Isolate.run(() => encodeWav(renderPerformance(melody, eighthSeconds, drone: drone)));
    final f = File('${(await _dir()).path}/ezgi.wav');
    await f.writeAsBytes(bytes, flush: true);
    return f.path;
  }

  /// Hazırlanan dosyayı baştan çalar.
  Future<void> play(String path) async {
    await _main.stop();
    await _main.setSource(DeviceFileSource(path, mimeType: 'audio/wav'));
    await _main.resume();
  }

  Stream<Duration> get position => _main.onPositionChanged;
  Stream<void> get completed => _main.onPlayerComplete;

  Future<void> stop() => _main.stop();

  Future<void> tap(int string, int fret) async {
    await _configure();
    final key = '$string-$fret';
    var path = _tapFiles[key];
    if (path == null) {
      final bytes = await Isolate.run(() => encodeWav(renderSingleNote(string, fret)));
      final f = File('${(await _dir()).path}/perde_$key.wav');
      await f.writeAsBytes(bytes, flush: true);
      path = _tapFiles[key] = f.path;
    }
    final p = _taps[_tapIdx];
    _tapIdx = (_tapIdx + 1) % _taps.length;
    await p.stop();
    await p.setSource(DeviceFileSource(path, mimeType: 'audio/wav'));
    await p.resume();
  }

  Future<void> dispose() async {
    await _main.dispose();
    for (final p in _taps) {
      await p.dispose();
    }
  }
}
