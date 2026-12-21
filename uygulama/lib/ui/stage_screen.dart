import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/pluck_synth.dart' show leadInSeconds;
import '../audio/saz_audio.dart';
import '../model/notation.dart';
import '../model/project.dart';
import 'theme.dart';
import 'widgets/stage_view.dart';

/// Kayıt ekranı: Başlat'a basınca kontroller kaybolur, ezgi çalar, notalar sapta yanar.
class StageScreen extends StatefulWidget {
  const StageScreen({super.key, required this.project, required this.audio, this.onEdit});
  final SazProject project;
  final SazAudio audio;
  final VoidCallback? onEdit;

  @override
  State<StageScreen> createState() => _StageScreenState();
}

enum _Phase { idle, preparing, playing, done }

class _StageScreenState extends State<StageScreen> with SingleTickerProviderStateMixin {
  late final ParsedMelody _melody;
  late final Ticker _ticker;
  final Stopwatch _clock = Stopwatch();
  Duration _offset = Duration.zero;
  StreamSubscription<Duration>? _posSub;
  _Phase _phase = _Phase.idle;
  double _now = 0;
  String? _error;

  double get _e => widget.project.eighthSeconds;

  @override
  void initState() {
    super.initState();
    _melody = expandRepeats(parseNotation(widget.project.notation), widget.project.repeats);
    _now = -leadInSeconds / _e;
    _ticker = createTicker(_tick);
  }

  void _tick(Duration _) {
    final secs = (_clock.elapsed + _offset).inMicroseconds / 1e6;
    final now = (secs - leadInSeconds) / _e;
    if (now > _melody.length + 1.5 / _e) {
      _finish();
      return;
    }
    setState(() => _now = now);
  }

  Future<void> _start() async {
    setState(() {
      _phase = _Phase.preparing;
      _error = null;
    });
    try {
      final path = await widget.audio.prepare(_melody, _e, widget.project.drone);
      if (!mounted) return;
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      _offset = Duration.zero;
      _posSub?.cancel();
      // Görüntüyü oynatıcının konumuna yavaşça hizala.
      _posSub = widget.audio.position.listen((p) {
        if (p == Duration.zero) return;
        final drift = p - (_clock.elapsed + _offset);
        if (drift.inMilliseconds.abs() > 30) _offset += drift ~/ 2;
      });
      await widget.audio.play(path);
      _clock
        ..reset()
        ..start();
      setState(() => _phase = _Phase.playing);
      if (!_ticker.isActive) _ticker.start();
    } catch (e) {
      setState(() {
        _phase = _Phase.idle;
        _error = 'Ses hazırlanamadı: $e';
      });
    }
  }

  void _finish() {
    _ticker.stop();
    _clock.stop();
    _posSub?.cancel();
    setState(() => _phase = _Phase.done);
  }

  Future<void> _stop() async {
    await widget.audio.stop();
    _finish();
    await _restoreUi();
    setState(() {
      _phase = _Phase.idle;
      _now = -leadInSeconds / _e;
    });
  }

  Future<void> _restoreUi() => SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  @override
  void dispose() {
    _ticker.dispose();
    _posSub?.cancel();
    widget.audio.stop();
    _restoreUi();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final overlay = _phase == _Phase.idle || _phase == _Phase.preparing;
    return Scaffold(
      backgroundColor: const Color(0xFF0C0203),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _phase == _Phase.done ? _stop : null,
        onDoubleTap: _phase == _Phase.playing ? _stop : null,
        child: Center(
          child: Stack(
            children: [
              StageView(
                title: widget.project.title,
                subtitle: widget.project.subtitle,
                melody: _melody,
                now: _now,
                eighthSeconds: _e,
              ),
              if (overlay) Positioned.fill(child: _controls(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _controls(BuildContext context) {
    final busy = _phase == _Phase.preparing;
    return ColoredBox(
      color: const Color(0xC7120405),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Geri',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back, color: SazColors.cream),
                  ),
                  const Spacer(),
                  if (widget.onEdit != null)
                    TextButton.icon(
                      onPressed: busy ? null : widget.onEdit,
                      icon: const Icon(Icons.edit),
                      label: const Text('Düzenle'),
                    ),
                ],
              ),
              const Spacer(),
              SizedBox(
                height: 64,
                child: FilledButton(
                  onPressed: busy ? null : _start,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  child: Text(busy ? 'Hazırlanıyor…' : '▶ Başlat'),
                ),
              ),
              const SizedBox(height: 12),
              if (_error != null)
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFFF9B8A)),
                ),
              const Text(
                'Başlat\'a basınca bu panel kaybolur. Ekran kaydını önce başlat. '
                'Ezgi bitince ekrana dokun, panel geri gelir. Çalarken durdurmak için iki kez dokun.',
                textAlign: TextAlign.center,
                style: TextStyle(color: SazColors.mute, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
