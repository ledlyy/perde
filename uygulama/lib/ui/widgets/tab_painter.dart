import 'package:material_ui/material_ui.dart';

import '../../model/notation.dart';
import '../../model/tuning.dart';
import '../theme.dart';

/// Kayan saz tablatürü: üç tel, perde numaraları, ölçü çizgileri, okuma çizgisi.
class TabStripPainter extends CustomPainter {
  TabStripPainter({required this.melody, required this.now});
  final ParsedMelody melody;
  final double now;

  void _txt(Canvas c, String s, Offset at, TextStyle st, {bool center = true}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: st),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(center ? at.dx - tp.width / 2 : at.dx, at.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final top = h * .2, gap = h * .3, px = w * .11, ox = w * .38, x0 = w * .25;
    for (var i = 0; i < 3; i++) {
      final y = top + i * gap;
      canvas.drawLine(
        Offset(x0, y),
        Offset(w, y),
        Paint()
          ..strokeWidth = 1
          ..shader = LinearGradient(
            colors: [SazColors.cream.withValues(alpha: .55), SazColors.cream.withValues(alpha: .12)],
          ).createShader(Rect.fromLTWH(x0, y - 1, w - x0, 2)),
      );
      _txt(
        canvas,
        '${openStrings[i].name} ${openStrings[i].note}',
        Offset(w * .06, y),
        TextStyle(color: SazColors.mute, fontSize: w * .03, fontWeight: FontWeight.w500),
        center: false,
      );
    }
    final bar = Paint()
      ..color = SazColors.cream.withValues(alpha: .18)
      ..strokeWidth = 1;
    for (final b in melody.bars) {
      final x = ox + (b - now) * px - px * .25;
      if (x > x0 && x < w) canvas.drawLine(Offset(x, top - gap * .4), Offset(x, top + gap * 2.4), bar);
    }
    final gold = Paint()..color = SazColors.gold;
    canvas.drawRect(Rect.fromLTWH(ox - 1.5, top - gap * .6, 3, gap * 2.9), gold);
    canvas.drawPath(
      Path()
        ..moveTo(ox - 7, top - gap * .6)
        ..lineTo(ox + 7, top - gap * .6)
        ..lineTo(ox, top - gap * .6 + 8)
        ..close(),
      gold,
    );
    final fs = w * .052;
    for (final n in melody.notes) {
      final x = ox + (n.start - now) * px;
      if (x < x0 - 10 || x > w + 20) continue;
      final y = top + n.string * gap;
      final on = now >= n.start && now < n.start + n.duration, past = now >= n.start + n.duration;
      final style = TextStyle(
        fontSize: on ? fs * 1.2 : fs,
        fontWeight: FontWeight.w700,
        height: 1,
        color: on ? SazColors.gold : (past ? SazColors.cream.withValues(alpha: .35) : SazColors.cream),
        shadows: on ? const [Shadow(color: Color(0xFFFFB52E), blurRadius: 14)] : null,
      );
      final tp = TextPainter(
        text: TextSpan(text: '${n.fret}', style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final tw = tp.width + 8;
      canvas.drawRect(Rect.fromLTWH(x - tw / 2, y - fs * .55, tw, fs * 1.1), Paint()..color = const Color(0xFF3A0D0E));
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant TabStripPainter old) => old.now != now || old.melody != melody;
}
