import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:perde_perde/audio/pluck_synth.dart';
import 'package:perde_perde/model/notation.dart';
import 'package:perde_perde/model/project.dart';

double _rms(Float32List s, int from, int to) {
  var sum = 0.0;
  for (var i = from; i < to; i++) {
    sum += s[i] * s[i];
  }
  return math.sqrt(sum / (to - from));
}

/// Öz ilinti ile temel frekans tahmini (80–1000 Hz).
double _pitch(Float32List s, int from, int to) {
  var best = 0, bestV = -1e9;
  for (var lag = sampleRate ~/ 1000; lag <= sampleRate ~/ 80; lag++) {
    var v = 0.0;
    for (var i = from; i < to - lag; i++) {
      v += s[i] * s[i + lag];
    }
    if (v > bestV) {
      bestV = v;
      best = lag;
    }
  }
  return sampleRate / best;
}

void main() {
  test('tel sesi doğru perdede ve sönümlü', () {
    final s = renderPluck(220);
    expect(s.length, (sampleRate * pluckSeconds).floor());
    final early = _rms(s, 2000, 6000), late = _rms(s, s.length - 6000, s.length - 2000);
    expect(early, greaterThan(.02));
    expect(late, lessThan(early));
    expect(_pitch(s, 4000, 12000), closeTo(220, 4));
  });

  test('örnek ezginin tamamı hazırlanır, sessiz başlar, taşmaz', () {
    final d = demoProject();
    final m = expandRepeats(parseNotation(d.notation), d.repeats);
    final out = renderPerformance(m, d.eighthSeconds, drone: d.drone);
    final expected = leadInSeconds + m.length * d.eighthSeconds + pluckSeconds;
    expect(out.length, closeTo(expected * sampleRate, 2));
    expect(_rms(out, 0, (sampleRate * .9).round()), lessThan(1e-4), reason: 'baştaki 1 sn sessiz');
    final firstNote = (leadInSeconds * sampleRate).round();
    expect(_rms(out, firstNote, firstNote + 8000), greaterThan(.02));
    expect(out.every((v) => v.abs() <= .9), isTrue);
  });

  test('WAV başlığı', () {
    final wav = encodeWav(Float32List.fromList([0, .5, -.5, 1]));
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    final b = ByteData.sublistView(wav);
    expect(b.getUint32(24, Endian.little), sampleRate);
    expect(b.getUint32(40, Endian.little), 8);
    expect(b.getInt16(44 + 6, Endian.little), 32767);
  });
}
