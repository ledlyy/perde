import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perde_perde/data/project_store.dart';
import 'package:perde_perde/model/notation.dart';
import 'package:perde_perde/model/project.dart';
import 'package:perde_perde/ui/theme.dart';
import 'package:perde_perde/ui/widgets/stage_view.dart';

void main() {
  test('proje deposu: ilk açılışta örnek, ekle, sil, Spotify bağlantılarını unut', () async {
    final dir = await Directory.systemTemp.createTemp('perde');
    final store = ProjectStore(directory: () async => dir);
    final first = await store.load();
    expect(first.single.title, 'Dere Geliyor Dere');
    final p = SazProject(
      id: 'p1',
      title: 'Yeni',
      notation: '0 2 4',
      updatedAt: DateTime.now(),
      spotify: const SpotifyTrackRef(id: 't', name: 'n', artists: 'a', url: 'https://open.spotify.com/track/t'),
    );
    expect((await store.upsert(p)).length, 2);
    await store.forgetSpotifyLinks();
    expect((await store.load()).firstWhere((x) => x.id == 'p1').spotify, isNull);
    expect((await store.delete('p1')).length, 1);
    await dir.delete(recursive: true);
  });

  testWidgets('sahne çizilir: başlık, düzen ve çalan nota', (tester) async {
    final d = demoProject();
    final m = expandRepeats(parseNotation(d.notation), d.repeats);
    await tester.binding.setSurfaceSize(const Size(360, 640));
    await tester.pumpWidget(
      MaterialApp(
        theme: sazTheme(),
        home: Scaffold(
          body: Center(
            child: StageView(title: d.title, subtitle: d.subtitle, melody: m, now: 0.2, eighthSeconds: d.eighthSeconds),
          ),
        ),
      ),
    );
    expect(find.text('Dere Geliyor Dere'), findsOneWidget);
    expect(find.textContaining('Bağlama düzeni'), findsOneWidget);
    // İlk nota alt telin 7. perdesi: Re.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Re'), findsOneWidget);
    expect(find.textContaining('7. perde'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
