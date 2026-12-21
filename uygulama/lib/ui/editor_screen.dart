import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../audio/saz_audio.dart';
import '../model/notation.dart';
import '../model/project.dart';
import '../model/tuning.dart';
import '../spotify/spotify_api.dart';
import 'spotify_picker.dart';
import 'theme.dart';

/// Nota düzenleyici: başlık, hız, nota metni ve sapa dokunarak yazma.
class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.project, required this.audio, this.spotify});
  final SazProject project;
  final SazAudio audio;

  /// Spotify bağlıysa başlık seçmek için.
  final SpotifyApi? spotify;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final _title = TextEditingController(text: widget.project.title);
  late final _subtitle = TextEditingController(text: widget.project.subtitle);
  late final _tempo = TextEditingController(text: '${widget.project.tempo}');
  late final _repeats = TextEditingController(text: '${widget.project.repeats}');
  late final _notes = TextEditingController(text: widget.project.notation);
  late bool _drone = widget.project.drone;
  late SpotifyTrackRef? _track = widget.project.spotify;
  double _duration = 1;
  bool _confirmClear = false;
  String? _error;
  int _noteCount = 0;

  @override
  void initState() {
    super.initState();
    _notes.addListener(_validate);
    _validate();
  }

  @override
  void dispose() {
    for (final c in [_title, _subtitle, _tempo, _repeats, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _validate() {
    String? err;
    var count = 0;
    try {
      count = parseNotation(_notes.text).notes.length;
    } on NotationException catch (e) {
      err = e.message;
    }
    setState(() {
      _error = err;
      _noteCount = count;
    });
  }

  void _append(String token) {
    _notes.text = appendToken(_notes.text, token);
    _confirmClear = false;
  }

  Future<void> _tap(int string, int fret) async {
    HapticFeedback.selectionClick();
    _append(noteToken(string, fret, _duration));
    try {
      await widget.audio.tap(string, fret);
    } catch (_) {}
  }

  void _save() {
    if (_error != null) return;
    final p = widget.project.copyWith(
      title: _title.text.trim().isEmpty ? 'Adsız ezgi' : _title.text.trim(),
      subtitle: _subtitle.text.trim(),
      tempo: (int.tryParse(_tempo.text) ?? 116).clamp(40, 240),
      repeats: (int.tryParse(_repeats.text) ?? 1).clamp(1, 8),
      drone: _drone,
      notation: _notes.text.trim(),
      updatedAt: DateTime.now(),
      spotify: _track,
      clearSpotify: _track == null,
    );
    Navigator.of(context).pop(p);
  }

  Future<void> _pickFromSpotify() async {
    final t = await showSpotifyPicker(context, widget.spotify!);
    if (t == null) return;
    setState(() {
      _track = t;
      _title.text = t.name;
      _subtitle.text = t.artists;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ezgiyi düzenle'),
        actions: [TextButton(onPressed: _error == null ? _save : null, child: const Text('Kaydet'))],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Ezginin adı'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _subtitle,
              decoration: const InputDecoration(labelText: 'Alt yazı'),
            ),
            const SizedBox(height: 10),
            _spotifyBox(),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tempo,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Hız (dörtlük/dk, 40–240)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _repeats,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Kaç kez çalsın (1–8)'),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _drone,
              onChanged: (v) => setState(() => _drone = v),
              title: const Text('Ölçü başlarında boş tellerden dem vursun'),
            ),
            const Divider(),
            Text('Sapa dokunarak yaz', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Önce süreyi seç, sonra perdeye dokun. Dokunduğun perde çalar ve ezginin sonuna eklenir. '
              'Turkuaz kenarlı olanlar koma perdeleri.',
              style: TextStyle(color: SazColors.mute),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final d in const [1.0, 2.0, 3.0, 4.0, .5])
                  ChoiceChip(
                    label: Text(d == 1 ? '1 sekizlik' : (d == .5 ? 'yarım' : '${d.toInt()}')),
                    selected: _duration == d,
                    onSelected: (_) => setState(() => _duration = d),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _fretBoard(),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(onPressed: () => _append(restToken(_duration)), child: const Text('Es ekle')),
                OutlinedButton(onPressed: () => _append('|'), child: const Text('Ölçü çizgisi')),
                OutlinedButton(
                  onPressed: () => _notes.text = removeLastToken(_notes.text),
                  child: const Text('Geri al'),
                ),
                OutlinedButton(
                  onPressed: () {
                    if (!_confirmClear) {
                      setState(() => _confirmClear = true);
                      return;
                    }
                    _notes.clear();
                    setState(() => _confirmClear = false);
                  },
                  child: Text(_confirmClear ? 'Emin misin? Tekrar dokun' : 'Hepsini sil'),
                ),
              ],
            ),
            const Divider(height: 32),
            TextField(
              controller: _notes,
              minLines: 4,
              maxLines: 10,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(fontFamily: 'monospace', fontFamilyFallback: ['Menlo', 'Courier'], height: 1.5),
              decoration: InputDecoration(
                labelText: 'Notalar',
                helperText: _error == null ? '$_noteCount nota' : null,
                errorText: _error,
              ),
            ),
            const SizedBox(height: 8),
            const ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('Nota yazımı nasıl?'),
              children: [
                Text(
                  'Her nota bir perde numarasıdır, boşlukla ayrılır. 0 boş tel, 7 yedinci perde. '
                  'Süre sekizlik cinsindendir: 7/2 iki sekizlik, 7 tek başına bir sekizlik, 7/0.5 yarım sekizlik. '
                  'Es için - ya da -/3. Ölçüleri | ile ayır.\n\n'
                  'Nota alt telde çalınır. Orta tel için başına o., üst tel için u. yaz: o.3 orta telin 3. perdesi.\n\n'
                  'Ara perdeler (koma perdeleri) 2, 5, 9, 12, 16 ve 19\'dur. Örnek: uşşak makamındaki Si, alt telin 2. perdesidir.\n\n'
                  'Telif hakkı süren bir şarkının ezgisini paylaşmadan önce hak sahibinin iznine dikkat et.',
                  style: TextStyle(color: SazColors.mute, height: 1.5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _spotifyBox() {
    final t = _track;
    if (t == null) {
      if (widget.spotify == null) return const SizedBox.shrink();
      return Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: _pickFromSpotify,
          icon: const Icon(Icons.library_music_outlined),
          label: const Text('Başlığı Spotify listemden seç'),
        ),
      );
    }
    return Card(
      color: SazColors.panel,
      child: ListTile(
        leading: const Icon(Icons.music_note, color: SazColors.turquoise),
        title: Text('${t.name} · ${t.artists}', maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: const Text('Parça bilgisi Spotify\'dan. Spotify sesi uygulamada çalınmaz.'),
        trailing: Wrap(
          children: [
            IconButton(
              tooltip: 'Spotify\'da aç',
              icon: const Icon(Icons.open_in_new),
              onPressed: () => launchUrl(Uri.parse(t.url), mode: LaunchMode.externalApplication),
            ),
            IconButton(
              tooltip: 'Bağlantıyı kaldır',
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => _track = null),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fretBoard() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        children: [
          for (var s = 0; s < 3; s++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(
                      '${openStrings[s].name} ${openStrings[s].note}',
                      style: const TextStyle(color: SazColors.mute, fontSize: 13),
                    ),
                  ),
                  for (var p = 0; p <= maxFret; p++) _fretKey(s, p),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _fretKey(int s, int p) {
    final n = noteNameOf(s, p);
    return Padding(
      padding: const EdgeInsets.only(right: 5),
      child: Semantics(
        button: true,
        label: '${openStrings[s].name} tel $p. perde, ${n.full}',
        child: Material(
          color: const Color(0xFF6A391C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
              color: n.microtonal ? SazColors.turquoise : const Color(0xFF8A5A3A),
              width: n.microtonal ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            splashColor: SazColors.gold,
            onTap: () => _tap(s, p),
            child: SizedBox(
              width: 48,
              height: 54,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$p',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: SazColors.cream),
                  ),
                  Text(
                    '${n.name}${n.microtonal ? '*' : ''}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFFF1DCC0)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
