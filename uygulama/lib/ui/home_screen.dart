import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../audio/saz_audio.dart';
import '../config.dart';
import '../data/project_store.dart';
import '../model/project.dart';
import '../spotify/spotify_api.dart';
import '../spotify/spotify_auth.dart';
import 'editor_screen.dart';
import 'stage_screen.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store, required this.auth, required this.audio});
  final ProjectStore store;
  final SpotifyAuth auth;
  final SazAudio audio;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<SazProject>? _projects;
  late final SpotifyApi _api = SpotifyApi(widget.auth);
  bool _spotifyOn = false;
  SpotifyProfile? _profile;
  bool _spotifyBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
    _checkSpotify();
  }

  Future<void> _load() async {
    final list = await widget.store.load();
    if (mounted) setState(() => _projects = list);
  }

  Future<void> _checkSpotify() async {
    final on = await widget.auth.isLoggedIn;
    if (!mounted) return;
    setState(() => _spotifyOn = on);
    if (on) {
      try {
        final me = await _api.me();
        if (mounted) setState(() => _profile = me);
      } catch (e) {
        if (!mounted) return;
        setState(() => _spotifyOn = false);
        _snack('$e');
      }
    }
  }

  void _snack(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  Future<void> _connect() async {
    setState(() => _spotifyBusy = true);
    try {
      await widget.auth.login();
      await _checkSpotify();
    } catch (e) {
      _snack('$e');
    } finally {
      if (mounted) setState(() => _spotifyBusy = false);
    }
  }

  Future<void> _disconnect() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Spotify bağlantısı kesilsin mi?'),
        content: const Text(
          'Bu cihazdaki Spotify oturumu ve projelerdeki Spotify parça bağlantıları silinir. Ezgilerin ve başlıkların kalır.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Bağlantıyı kes')),
        ],
      ),
    );
    if (ok != true) return;
    await widget.auth.logout();
    await widget.store.forgetSpotifyLinks();
    setState(() {
      _spotifyOn = false;
      _profile = null;
    });
    _load();
  }

  Future<void> _open(SazProject p) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StageScreen(project: p, audio: widget.audio, onEdit: () => _edit(p, replaceStage: true)),
      ),
    );
  }

  Future<void> _edit(SazProject p, {bool replaceStage = false}) async {
    final nav = Navigator.of(context);
    final route = MaterialPageRoute<SazProject>(
      builder: (_) => EditorScreen(project: p, audio: widget.audio, spotify: _spotifyOn ? _api : null),
    );
    final saved = replaceStage ? await nav.pushReplacement<SazProject, void>(route) : await nav.push(route);
    if (saved == null) return;
    final list = await widget.store.upsert(saved);
    if (!mounted) return;
    setState(() => _projects = list);
    if (replaceStage) _open(saved);
  }

  void _newProject() => _edit(
    SazProject(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: '',
      notation: '',
      updatedAt: DateTime.now(),
      repeats: 1,
    ),
  );

  Future<void> _delete(SazProject p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('"${p.title}" silinsin mi?'),
        content: const Text('Bu ezgi cihazdan silinir, geri alınamaz.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sil')),
        ],
      ),
    );
    if (ok != true) return;
    final list = await widget.store.delete(p.id);
    if (mounted) setState(() => _projects = list);
  }

  Future<void> _duplicate(SazProject p) async {
    final copy = SazProject.fromJson({
      ...p.toJson(),
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'title': '${p.title} (kopya)',
      'updatedAt': DateTime.now().toIso8601String(),
    });
    final list = await widget.store.upsert(copy);
    if (mounted) setState(() => _projects = list);
  }

  @override
  Widget build(BuildContext context) {
    final list = _projects;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          AppConfig.appName,
          style: TextStyle(fontFamily: serifFamily, fontFamilyFallback: serifFallback, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Hakkında',
            icon: const Icon(Icons.info_outline),
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: AppConfig.appName,
              applicationVersion: '1.0.0',
              children: [
                const Text(
                  'Saz için nota nota video şablonu. Notaları sen yazarsın; örnek ezgiler anonim türkülerdir.',
                ),
                TextButton(
                  onPressed: () => launchUrl(Uri.parse(AppConfig.website), mode: LaunchMode.externalApplication),
                  child: const Text('perde.dorlion.tech'),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newProject,
        icon: const Icon(Icons.add),
        label: const Text('Yeni ezgi'),
      ),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
              children: [
                _spotifyCard(),
                const SizedBox(height: 8),
                if (list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('Henüz ezgi yok. "Yeni ezgi" ile başla.', textAlign: TextAlign.center),
                  ),
                for (final p in list)
                  Card(
                    color: SazColors.panel,
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: SazColors.red,
                        child: Icon(Icons.play_arrow, color: SazColors.gold),
                      ),
                      title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                        [if (p.subtitle.isNotEmpty) p.subtitle, '${p.tempo} vuruş/dk'].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => p.notation.trim().isEmpty ? _edit(p) : _open(p),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) => switch (v) {
                          'edit' => _edit(p),
                          'copy' => _duplicate(p),
                          _ => _delete(p),
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                          PopupMenuItem(value: 'copy', child: Text('Kopyasını al')),
                          PopupMenuItem(value: 'delete', child: Text('Sil')),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _spotifyCard() {
    if (!AppConfig.spotifyConfigured) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.link_off),
          title: Text('Spotify bağlantısı bu sürümde kapalı'),
          subtitle: Text('Geliştirici: SPOTIFY_CLIENT_ID ile derle (README).'),
        ),
      );
    }
    if (_spotifyOn) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.check_circle, color: SazColors.turquoise),
          title: Text('Spotify: ${_profile?.displayName ?? 'bağlı'}'),
          subtitle: const Text('Ezgi düzenlerken başlığı Spotify listenden seçebilirsin.'),
          trailing: TextButton(onPressed: _disconnect, child: const Text('Bağlantıyı kes')),
        ),
      );
    }
    return Card(
      child: ListTile(
        leading: const Icon(Icons.library_music_outlined),
        title: const Text('Spotify hesabını bağla'),
        subtitle: const Text('Son dinlediklerinden ve beğendiklerinden başlık seçmek için. İsteğe bağlı.'),
        trailing: _spotifyBusy
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
            : FilledButton(onPressed: _connect, child: const Text('Bağlan')),
      ),
    );
  }
}
