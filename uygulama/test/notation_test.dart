import 'package:flutter_test/flutter_test.dart';
import 'package:perde_perde/model/notation.dart';
import 'package:perde_perde/model/project.dart';
import 'package:perde_perde/model/tuning.dart';

void main() {
  group('nota çözümleme', () {
    test('perde, süre, tel, es ve ölçü', () {
      final m = parseNotation('7 o.3/2 u.0/0.5 -/3 | 10,5');
      expect(m.notes.length, 5); // "10,5" iki ayrı nota: 10 ve 5
      expect(m.notes[0].fret, 7);
      expect(m.notes[0].string, 0);
      expect(m.notes[1].string, 1);
      expect(m.notes[1].duration, 2);
      expect(m.notes[2].string, 2);
      expect(m.notes[2].duration, .5);
      expect(m.bars, [6.5]);
      expect(m.notes[3].start, 6.5);
      expect(m.notes[3].fret, 10);
      expect(m.notes[4].fret, 5);
      expect(m.length, 8.5);
    });

    test('hatalı belirteçler anlaşılır hata verir', () {
      expect(() => parseNotation('x'), throwsA(isA<NotationException>()));
      expect(() => parseNotation('24'), throwsA(isA<NotationException>()));
      expect(() => parseNotation('7/0'), throwsA(isA<NotationException>()));
      expect(() => parseNotation('- | -'), throwsA(isA<NotationException>()));
    });

    test('örnek ezgi çözülür ve tekrar ölçüleri doğru', () {
      final d = demoProject();
      final m = parseNotation(d.notation);
      final e = expandRepeats(m, 2);
      expect(e.notes.length, m.notes.length * 2);
      expect(e.length, m.length * 2);
      expect(e.bars.first, 0);
      expect(e.bars.contains(m.length), isTrue);
      expect(m.length % 9, 0, reason: '9/8 karşılama: ölçüler 9 sekizlik');
    });

    test('dokunarak yazma belirteçleri', () {
      expect(noteToken(0, 7, 1), '7');
      expect(noteToken(1, 3, 2), 'o.3/2');
      expect(noteToken(2, 0, .5), 'u.0/0.5');
      expect(restToken(3), '-/3');
      var t = appendToken('', '7');
      t = appendToken(t, '|');
      expect(t, '7 |');
      expect(removeLastToken(t), '7');
      expect(parseNotation(appendToken(t, noteToken(1, 3, 2))).notes.length, 2);
    });
  });

  group('perde ve nota adları', () {
    test('boş teller', () {
      expect(noteNameOf(0, 0).name, 'La');
      expect(noteNameOf(1, 0).name, 'Sol');
      expect(noteNameOf(2, 0).name, 'Re');
    });
    test('oktav ve beşli', () {
      expect(frequencyOf(0, 17), closeTo(440, .001));
      expect(frequencyOf(2, 10), closeTo(146.83 * 1.5, .001));
      expect(noteNameOf(0, 7).name, 'Re'); // La + dörtlü = Re
    });
    test('koma perdeleri işaretli', () {
      for (final p in microtonalFrets) {
        expect(noteNameOf(0, p).microtonal, isTrue, reason: 'perde $p');
      }
      expect(noteNameOf(0, 2).name, 'Si'); // uşşak Si
      expect(noteNameOf(0, 3).microtonal, isFalse);
    });
    test('perdeler eşikten uzaklaştıkça sıklaşır', () {
      for (var p = 1; p <= maxFret; p++) {
        expect(fretX(p), greaterThan(fretX(p - 1)));
      }
    });
  });

  test('proje JSON gidiş dönüş', () {
    final p = demoProject().copyWith(
      spotify: const SpotifyTrackRef(id: 'x', name: 'Ad', artists: 'Biri', url: 'https://open.spotify.com/track/x'),
    );
    final back = SazProject.fromJson(p.toJson());
    expect(back.notation, p.notation);
    expect(back.spotify?.url, p.spotify!.url);
    final noLink = SazProject.fromJson({
      ...p.toJson(),
      'spotify': {'url': 'https://kotu.example/x'},
    });
    expect(noLink.spotify, isNull, reason: 'yalnızca open.spotify.com bağlantıları kabul edilir');
  });
}
