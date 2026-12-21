import 'package:material_ui/material_ui.dart';

import '../../model/notation.dart';
import '../../model/tuning.dart';
import '../theme.dart';
import 'neck_painter.dart';
import 'tab_painter.dart';

/// 9:16 reels sahnesi. [now] sekizlik cinsinden zamandır; eksi ise henüz başlamadı.
class StageView extends StatelessWidget {
  const StageView({
    super.key,
    required this.title,
    required this.subtitle,
    required this.melody,
    required this.now,
    required this.eighthSeconds,
  });

  final String title;
  final String subtitle;
  final ParsedMelody melody;
  final double now;
  final double eighthSeconds;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 9 / 16,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth, h = c.maxHeight;
          final ci = NeckLightsPainter.currentIndex(melody.notes, now);
          final cur = ci >= 0 ? melody.notes[ci] : null;
          final name = cur == null ? null : noteNameOf(cur.string, cur.fret);
          final neckW = w * 1.75, neckH = neckW * neckViewBox.height / neckViewBox.width;
          return ClipRect(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-.2, .16),
                  radius: 1.05,
                  colors: [SazColors.ember, SazColors.red, SazColors.deep],
                  stops: [0, .38, 1],
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: h * .09,
                    child: Opacity(opacity: .13, child: CustomPaint(painter: _MotifPainter(h * .044))),
                  ),
                  Positioned(
                    left: w * .06,
                    right: w * .06,
                    top: h * .095,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: serifFamily,
                            fontFamilyFallback: serifFallback,
                            fontWeight: FontWeight.w800,
                            fontSize: w * .076,
                            height: 1.05,
                            color: SazColors.cream,
                          ),
                        ),
                        if (subtitle.isNotEmpty)
                          Padding(
                            padding: EdgeInsets.only(top: h * .006),
                            child: Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: w * .035, color: SazColors.mute),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: w * .06,
                    top: h * .178,
                    child: Text.rich(
                      TextSpan(
                        text: 'Bağlama düzeni: ',
                        children: [
                          TextSpan(
                            text: openStrings.map((s) => '${s.name} ${s.note}').join(' · '),
                            style: const TextStyle(color: SazColors.turquoise, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      style: TextStyle(fontSize: w * .03, color: SazColors.mute),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: h * .21,
                    height: h * .13,
                    child: CustomPaint(
                      painter: TabStripPainter(melody: melody, now: now),
                    ),
                  ),
                  Positioned(
                    left: w * .06,
                    right: w * .06,
                    top: h * .355,
                    child: AnimatedOpacity(
                      opacity: name == null ? 0 : 1,
                      duration: const Duration(milliseconds: 300),
                      child: name == null
                          ? const SizedBox.shrink()
                          : Wrap(
                              crossAxisAlignment: WrapCrossAlignment.end,
                              spacing: w * .02,
                              runSpacing: 4,
                              children: [
                                Text(
                                  name.name,
                                  style: TextStyle(
                                    fontFamily: serifFamily,
                                    fontFamilyFallback: serifFallback,
                                    fontWeight: FontWeight.w800,
                                    fontSize: w * .10,
                                    height: 1,
                                    color: SazColors.gold,
                                  ),
                                ),
                                Text(
                                  '${name.accidental.isEmpty ? '' : '${name.accidental} · '}'
                                  '${openStrings[cur!.string].name.toLowerCase()} tel, '
                                  '${cur.fret == 0 ? 'boş tel' : '${cur.fret}. perde'}',
                                  style: TextStyle(fontSize: w * .036, color: SazColors.mute),
                                ),
                                if (name.microtonal)
                                  Container(
                                    padding: EdgeInsets.symmetric(horizontal: w * .024, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: SazColors.turquoise,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      'koma perdesi',
                                      style: TextStyle(
                                        fontSize: w * .031,
                                        color: const Color(0xFF08201D),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ),
                  Positioned(
                    left: -w * .18,
                    top: h * .44,
                    width: neckW,
                    height: neckH,
                    child: Transform(
                      alignment: const Alignment(-.4, -.2),
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, -1 / (w * 1.2))
                        ..rotateX(0.7853981633974483)
                        ..rotateZ(0.6981317007977318),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const RepaintBoundary(child: CustomPaint(painter: NeckPainter())),
                          CustomPaint(
                            painter: NeckLightsPainter(notes: melody.notes, now: now, eighthSeconds: eighthSeconds),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Üst şeritteki baklava deseni.
class _MotifPainter extends CustomPainter {
  _MotifPainter(this.tile);
  final double tile;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = SazColors.gold;
    for (var x = 0.0; x < size.width + tile; x += tile) {
      for (var y = 0.0; y < size.height + tile; y += tile) {
        final c = Offset(x + tile / 2, y + tile / 2), r = tile / 2;
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy - r)
            ..lineTo(c.dx + r, c.dy)
            ..lineTo(c.dx, c.dy + r)
            ..lineTo(c.dx - r, c.dy)
            ..close(),
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MotifPainter old) => old.tile != tile;
}
