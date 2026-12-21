import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../model/notation.dart';
import '../../model/tuning.dart';
import '../theme.dart';

/// Sapın çizim alanı (SVG viewBox ile aynı): x -190..710, y -60..110.
const Rect neckViewBox = Rect.fromLTWH(-190, -60, 900, 170);
const double _scale = 1000;
const double _neckLen = _scale * .66;

/// Tellerin y konumu: alt, orta, üst.
const List<double> stringY = [56, 35, 14];

double _fx(int p) => fretX(p, scale: _scale);

/// Perdenin üzerindeki parmak noktası.
double fingerX(int p) => p == 0 ? -9 : _fx(p) - math.min(8, (_fx(p) - _fx(p - 1)) * .38);

void _text(Canvas c, String s, Offset center, double size, Color color, {FontWeight weight = FontWeight.w700}) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(fontSize: size, color: color, fontWeight: weight, height: 1),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
}

/// Sabit sap: kafa, burgular, perdeler, teller.
class NeckPainter extends CustomPainter {
  const NeckPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / neckViewBox.width;
    canvas.scale(s);
    canvas.translate(-neckViewBox.left, -neckViewBox.top);

    final head = Path()
      ..moveTo(-6, -2)
      ..lineTo(-178, 6)
      ..quadraticBezierTo(-188, 35, -178, 64)
      ..lineTo(-6, 72)
      ..close();
    canvas.drawPath(
      head,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8A4C27), Color(0xFF4A250F)],
        ).createShader(const Rect.fromLTWH(-188, -2, 182, 74)),
    );
    for (var i = 0; i < 7; i++) {
      final x = -28.0 - i * 22, up = i.isEven;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 4, up ? -22 : 62, 8, 18), const Radius.circular(3)),
        Paint()..color = const Color(0xFF3A1C0B),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, up ? -24 : 82), width: 18, height: 12),
        Paint()..color = const Color(0xFF2B1407),
      );
    }
    const neck = Rect.fromLTWH(0, -4, _neckLen, 78);
    canvas.drawRect(
      neck,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF9A5A30), Color(0xFF7B4322), Color(0xFF4E2812)],
          stops: [0, .5, 1],
        ).createShader(neck),
    );
    canvas.drawRect(const Rect.fromLTWH(0, -4, _neckLen, 3), Paint()..color = const Color(0xB3C78A55));
    final grain = Paint()
      ..color = const Color(0x733B1D0A)
      ..strokeWidth = .7
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 9; i++) {
      final y = 4 + i * 8.2;
      canvas.drawPath(
        Path()
          ..moveTo(0, y)
          ..cubicTo(200, y + 2, 420, y - 2, _neckLen, y + 1),
        grain,
      );
    }
    canvas.drawRect(const Rect.fromLTWH(-6, -4, 7, 78), Paint()..color = const Color(0xFFEFE3C6));

    final fret = Paint()
      ..color = const Color(0xFFEFE0BD)
      ..strokeWidth = 1.1;
    for (var p = 1; p <= maxFret; p++) {
      final x = _fx(p), micro = noteNameOf(0, p).microtonal;
      canvas.drawLine(Offset(x - 1.2, -6), Offset(x - 1.2, 76), fret);
      canvas.drawLine(Offset(x + 1.2, -6), Offset(x + 1.2, 76), fret);
      _text(
        canvas,
        '$p',
        Offset(x - (x - _fx(p - 1)) / 2, -18),
        micro ? 11 : 15,
        micro ? SazColors.turquoise.withValues(alpha: .95) : SazColors.cream.withValues(alpha: .85),
      );
    }
    const groups = [
      [54.5, 58.0],
      [33.5, 37.0],
      [12.0, 15.0, 18.0],
    ];
    for (var i = 0; i < groups.length; i++) {
      for (var j = 0; j < groups[i].length; j++) {
        final y = groups[i][j];
        canvas.drawLine(
          Offset(-6, y + 1.4),
          const Offset(_neckLen, 0) + Offset(0, y + 1.4),
          Paint()
            ..color = const Color(0xFF1A0C05)
            ..strokeWidth = 1.6,
        );
        final bass = i == 2 && j == 2;
        canvas.drawLine(
          Offset(-6, y),
          Offset(_neckLen, y),
          Paint()
            ..color = bass ? const Color(0xFFB9A27A) : const Color(0xFFE8E3D8)
            ..strokeWidth = bass ? 1.2 : .9,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant NeckPainter oldDelegate) => false;
}

/// Sapın üstündeki ışıklar: çalan nota, iz, sıradaki notalar.
class NeckLightsPainter extends CustomPainter {
  NeckLightsPainter({required this.notes, required this.now, required this.eighthSeconds});

  final List<NoteEvent> notes;

  /// Şu anki zaman, sekizlik.
  final double now;
  final double eighthSeconds;

  static int currentIndex(List<NoteEvent> notes, double now) {
    var ci = -1;
    for (var i = 0; i < notes.length; i++) {
      if (notes[i].start <= now) {
        ci = i;
      } else {
        break;
      }
    }
    return ci;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / neckViewBox.width;
    canvas.scale(s);
    canvas.translate(-neckViewBox.left, -neckViewBox.top);
    final ci = currentIndex(notes, now);

    final next = <NoteEvent>[];
    for (var j = ci + 1; j < notes.length && next.length < 3; j++) {
      final n = notes[j];
      if (ci >= 0 && n.fret == notes[ci].fret && n.string == notes[ci].string) continue;
      if (!next.any((q) => q.fret == n.fret && q.string == n.string)) next.add(n);
    }
    const opac = [.35, .55, .85];
    final rev = next.reversed.toList();
    for (var k = 0; k < rev.length; k++) {
      final n = rev[k], o = opac[k + 3 - rev.length], c = Offset(fingerX(n.fret), stringY[n.string]);
      canvas.drawCircle(c, 10.5, Paint()..color = const Color(0xFF22090A).withValues(alpha: o));
      canvas.drawCircle(
        c,
        10.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = SazColors.cream.withValues(alpha: .5 * o),
      );
      _text(canvas, '${n.fret}', c, 11, SazColors.cream.withValues(alpha: o));
    }
    if (ci < 0) return;
    final n = notes[ci], c = Offset(fingerX(n.fret), stringY[n.string]);
    final k = math.max(0.0, 1 - (now - n.start) / (n.duration + 1.2));
    final trail = Rect.fromLTWH(c.dx, c.dy - 1.6, 190, 3.2);
    canvas.drawLine(
      c,
      c + const Offset(190, 0),
      Paint()
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            const Color(0xFFFFD35A).withValues(alpha: k * .95),
            const Color(0x00FFD35A),
          ],
        ).createShader(trail),
    );
    final ga = .35 + .65 * k;
    canvas.drawCircle(
      c,
      38,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFD76A).withValues(alpha: .95 * ga),
            const Color(0xFFFFB52E).withValues(alpha: .45 * ga),
            const Color(0x00FF9A1F),
          ],
          stops: const [0, .35, 1],
        ).createShader(Rect.fromCircle(center: c, radius: 38)),
    );
    // Basılınca kısa bir büyüme (0.28 sn).
    final since = (now - n.start) * eighthSeconds;
    final t = (since / .28).clamp(0.0, 1.0);
    final pop = 1.45 - .45 * Curves.easeOut.transform(t);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(pop);
    canvas.drawCircle(Offset.zero, 11.5, Paint()..color = SazColors.gold);
    canvas.drawCircle(
      Offset.zero,
      11.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFFFFF3C4),
    );
    _text(canvas, '${n.fret}', Offset.zero, 12, const Color(0xFF3A1205));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant NeckLightsPainter old) => old.now != now || old.notes != notes;
}
