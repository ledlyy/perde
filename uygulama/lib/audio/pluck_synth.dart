import 'dart:math' as math;
import 'dart:typed_data';

import '../model/notation.dart';
import '../model/tuning.dart';

/// Tezene vuruşu benzetimi: Karplus-Strong, iki hafif akortsuz tel (çift tel).
/// Ağır işler [renderPerformance] içinde yapılır; arayüz bunu ayrı bir isolate'te çağırır.
const int sampleRate = 44100;
const double pluckSeconds = 2.4;

/// Notalar başlamadan önceki sessiz pay, saniye. Görüntü de bu kadar bekler.
const double leadInSeconds = 1.0;

Float32List renderPluck(double freq, {double seconds = pluckSeconds, int seed = 1}) {
  final n = (sampleRate * seconds).floor();
  final out = Float32List(n);
  final rnd = math.Random(seed ^ (freq * 1000).round());
  for (final det in const [-3.0, 3.5]) {
    final period = sampleRate / (freq * math.pow(2, det / 1200));
    var len = (period + .5).floor();
    var d = period + .5 - len;
    if (d < .15) {
      len--;
      d += 1;
    }
    final c = (1 - d) / (1 + d);
    final line = Float32List(len);
    var lp = 0.0;
    for (var i = 0; i < len; i++) {
      lp = lp * .25 + (rnd.nextDouble() * 2 - 1) * .75;
      line[i] = lp;
    }
    final decay = math.pow(.42, 1 / (freq * 1.6)).toDouble();
    var i = 0;
    var ax = 0.0, ay = 0.0;
    for (var s = 0; s < n; s++) {
      final cur = line[i];
      final next = line[i + 1 == len ? 0 : i + 1];
      final avg = (cur + next) * .5 * decay;
      final ap = c * avg + ax - c * ay;
      ax = avg;
      ay = ap;
      line[i] = ap;
      out[s] += cur * .5;
      i = i + 1 == len ? 0 : i + 1;
    }
  }
  return out;
}

class _Biquad {
  _Biquad(this.b0, this.b1, this.b2, this.a1, this.a2);
  final double b0, b1, b2, a1, a2;
  double x1 = 0, x2 = 0, y1 = 0, y2 = 0;

  factory _Biquad.highpass(double f, double q) {
    final w = 2 * math.pi * f / sampleRate, al = math.sin(w) / (2 * q), cw = math.cos(w), a0 = 1 + al;
    return _Biquad((1 + cw) / 2 / a0, -(1 + cw) / a0, (1 + cw) / 2 / a0, -2 * cw / a0, (1 - al) / a0);
  }
  factory _Biquad.peaking(double f, double q, double db) {
    final a = math.pow(10, db / 40).toDouble(), w = 2 * math.pi * f / sampleRate, al = math.sin(w) / (2 * q);
    final cw = math.cos(w), a0 = 1 + al / a;
    return _Biquad((1 + al * a) / a0, -2 * cw / a0, (1 - al * a) / a0, -2 * cw / a0, (1 - al / a) / a0);
  }
  factory _Biquad.highShelf(double f, double db) {
    final a = math.pow(10, db / 40).toDouble(), w = 2 * math.pi * f / sampleRate, cw = math.cos(w);
    final al = math.sin(w) / 2 * math.sqrt2, sa = 2 * math.sqrt(a) * al;
    final a0 = (a + 1) - (a - 1) * cw + sa;
    return _Biquad(
      a * ((a + 1) + (a - 1) * cw + sa) / a0,
      -2 * a * ((a - 1) + (a + 1) * cw) / a0,
      a * ((a + 1) + (a - 1) * cw - sa) / a0,
      2 * ((a - 1) - (a + 1) * cw) / a0,
      ((a + 1) - (a - 1) * cw - sa) / a0,
    );
  }

  void process(Float32List s) {
    for (var i = 0; i < s.length; i++) {
      final x = s[i];
      final y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
      x2 = x1;
      x1 = x;
      y2 = y1;
      y1 = y;
      s[i] = y;
    }
  }
}

/// Küçük bir oda yankısı (Schroeder: 4 tarak + 2 tüm geçiren süzgeç).
Float32List _reverb(Float32List x) {
  final y = Float32List(x.length);
  const combs = [1557, 1617, 1491, 1422];
  const fb = .80, damp = .3;
  for (final len in combs) {
    final buf = Float32List(len);
    var idx = 0;
    var store = 0.0;
    for (var i = 0; i < x.length; i++) {
      final o = buf[idx];
      store = o * (1 - damp) + store * damp;
      buf[idx] = x[i] + store * fb;
      y[i] += o * .25;
      idx = idx + 1 == len ? 0 : idx + 1;
    }
  }
  for (final len in const [556, 441]) {
    final buf = Float32List(len);
    var idx = 0;
    for (var i = 0; i < y.length; i++) {
      final b = buf[idx];
      final o = -y[i] + b;
      buf[idx] = y[i] + b * .5;
      y[i] = o;
      idx = idx + 1 == len ? 0 : idx + 1;
    }
  }
  return y;
}

/// Ses rengini veren zincir: alçak kesme, gövde tınısı, parlaklık, yankı, sıkıştırma.
void _master(Float32List s) {
  for (var i = 0; i < s.length; i++) {
    s[i] *= .85;
  }
  _Biquad.highpass(110, .707).process(s);
  _Biquad.peaking(380, 1.2, 4).process(s);
  _Biquad.highShelf(2800, 4).process(s);
  final wet = _reverb(s);
  for (var i = 0; i < s.length; i++) {
    s[i] = s[i] * .9 + wet[i] * .22;
  }
  // Basit sıkıştırıcı: eşik -16 dB, oran 3.
  final thr = math.pow(10, -16 / 20).toDouble();
  var env = 0.0;
  final att = math.exp(-1 / (sampleRate * .003)), rel = math.exp(-1 / (sampleRate * .25));
  for (var i = 0; i < s.length; i++) {
    final a = s[i].abs();
    env = a > env ? att * env + (1 - att) * a : rel * env + (1 - rel) * a;
    if (env > thr) s[i] *= math.pow(env / thr, 1 / 3 - 1).toDouble();
  }
  var peak = 0.0;
  for (final v in s) {
    if (v.abs() > peak) peak = v.abs();
  }
  if (peak > .89) {
    final g = .89 / peak;
    for (var i = 0; i < s.length; i++) {
      s[i] *= g;
    }
  }
}

class _Hit {
  _Hit(this.freq, this.at, this.end, this.vol);
  final double freq, at, vol;
  final double? end;
}

void _mix(Float32List out, Float32List src, double at, double? end, double vol) {
  final start = (at * sampleRate).round();
  final endIdx = end == null ? null : (end * sampleRate).round();
  final fade = (.09 * sampleRate).round();
  for (var i = 0; i < src.length; i++) {
    final o = start + i;
    if (o < 0) continue;
    if (o >= out.length) break;
    var g = vol;
    if (endIdx != null && o > endIdx) {
      final k = (o - endIdx) / fade;
      if (k >= 1) break;
      g *= math.pow(.001, k).toDouble();
    }
    out[o] += src[i] * g;
  }
}

/// Ezginin tamamını tek ses dosyası olarak hazırlar.
/// Notalar [leadInSeconds] sonra başlar; zamanlar sekizlik × [eighthSeconds].
Float32List renderPerformance(ParsedMelody m, double eighthSeconds, {bool drone = true}) {
  final total = leadInSeconds + m.length * eighthSeconds + pluckSeconds;
  final out = Float32List((total * sampleRate).ceil());
  final hits = <_Hit>[];
  final notes = m.notes;
  for (var i = 0; i < notes.length; i++) {
    final n = notes[i];
    double? end;
    for (var j = i + 1; j < notes.length; j++) {
      if (notes[j].string == n.string) {
        end = leadInSeconds + notes[j].start * eighthSeconds - .005;
        break;
      }
    }
    hits.add(_Hit(frequencyOf(n.string, n.fret), leadInSeconds + n.start * eighthSeconds, end, .9));
  }
  if (drone) {
    for (final b in m.bars) {
      final t = leadInSeconds + b * eighthSeconds;
      hits.add(_Hit(frequencyOf(2, 0), t - .012, t + eighthSeconds * 2.5, .2));
      hits.add(_Hit(frequencyOf(1, 0), t + .004, t + eighthSeconds * 2.5, .16));
    }
  }
  final cache = <int, Float32List>{};
  for (final h in hits) {
    final key = (h.freq * 100).round();
    final src = cache.putIfAbsent(key, () => renderPluck(h.freq));
    _mix(out, src, h.at, h.end, h.vol);
  }
  _master(out);
  return out;
}

/// Editörde perdeye dokununca çalan kısa ses.
Float32List renderSingleNote(int string, int fret, {double seconds = 1.6}) {
  final out = Float32List((seconds * sampleRate).ceil());
  _mix(out, renderPluck(frequencyOf(string, fret), seconds: seconds), 0, seconds - .1, .9);
  _master(out);
  return out;
}

/// 16 bit tek kanal WAV.
Uint8List encodeWav(Float32List samples) {
  final dataLen = samples.length * 2;
  final b = ByteData(44 + dataLen);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      b.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  b.setUint32(4, 36 + dataLen, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, 1, Endian.little);
  b.setUint32(24, sampleRate, Endian.little);
  b.setUint32(28, sampleRate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  str(36, 'data');
  b.setUint32(40, dataLen, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    b.setInt16(44 + i * 2, (samples[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return b.buffer.asUint8List();
}
