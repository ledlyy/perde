import 'tuning.dart';

/// Tek bir nota: hangi telde, hangi perdede, ne zaman, ne kadar (sekizlik).
class NoteEvent {
  const NoteEvent({required this.fret, required this.string, required this.start, required this.duration});
  final int fret;
  final int string; // 0 alt, 1 orta, 2 üst
  final double start;
  final double duration;

  NoteEvent shifted(double by) => NoteEvent(fret: fret, string: string, start: start + by, duration: duration);
}

class ParsedMelody {
  const ParsedMelody(this.notes, this.bars, this.length);
  final List<NoteEvent> notes;
  final List<double> bars;
  final double length;
}

class NotationException implements Exception {
  NotationException(this.message);
  final String message;
  @override
  String toString() => message;
}

final RegExp _tokenRe = RegExp(r'\||[^\s|,]+');
final RegExp _noteRe = RegExp(r'^(?:([aou])\.)?(-|\d{1,2})(?:/(\d+(?:[.,]\d+)?))?$', caseSensitive: false);

/// Nota metnini çözer. Biçim: `perde/süre`, süre sekizlik; `o.` orta tel,
/// `u.` üst tel; `-` es; `|` ölçü çizgisi.
ParsedMelody parseNotation(String text) {
  final notes = <NoteEvent>[];
  final bars = <double>[];
  var t = 0.0;
  for (final m in _tokenRe.allMatches(text)) {
    final tok = m.group(0)!;
    if (tok == '|') {
      bars.add(t);
      continue;
    }
    final n = _noteRe.firstMatch(tok);
    if (n == null) throw NotationException('Anlaşılmadı: "$tok"');
    final d = double.tryParse((n.group(3) ?? '1').replaceAll(',', '.')) ?? 0;
    if (!(d > 0) || d > 64) throw NotationException('Süre hatalı: "$tok"');
    if (n.group(2) != '-') {
      final p = int.parse(n.group(2)!);
      if (p > maxFret) throw NotationException('En yüksek perde $maxFret: "$tok"');
      const strings = {'a': 0, 'o': 1, 'u': 2};
      notes.add(NoteEvent(fret: p, string: strings[(n.group(1) ?? 'a').toLowerCase()]!, start: t, duration: d));
    }
    t += d;
  }
  if (notes.isEmpty) throw NotationException('Hiç nota yok.');
  return ParsedMelody(notes, bars, t);
}

/// Notayı tekrar sayısı kadar uzatır, ölçü başlarını toplar.
ParsedMelody expandRepeats(ParsedMelody m, int repeats) {
  final notes = <NoteEvent>[];
  final bars = <double>{};
  for (var k = 0; k < repeats; k++) {
    final off = k * m.length;
    notes.addAll(m.notes.map((n) => n.shifted(off)));
    for (final b in [0.0, ...m.bars]) {
      if (b < m.length) bars.add(b + off);
    }
  }
  return ParsedMelody(notes, bars.toList()..sort(), m.length * repeats);
}

String _fmt(double d) => d == d.roundToDouble() ? d.toInt().toString() : d.toString();

/// Dokunarak yazma için tek nota belirteci.
String noteToken(int string, int fret, double duration) =>
    '${const ['', 'o.', 'u.'][string]}$fret${duration == 1 ? '' : '/${_fmt(duration)}'}';

String restToken(double duration) => duration == 1 ? '-' : '-/${_fmt(duration)}';

String appendToken(String text, String token) => '${text.trim()} $token'.trim();

String removeLastToken(String text) {
  final parts = text.trim().split(RegExp(r'\s+'))..removeWhere((s) => s.isEmpty);
  if (parts.isNotEmpty) parts.removeLast();
  return parts.join(' ');
}
