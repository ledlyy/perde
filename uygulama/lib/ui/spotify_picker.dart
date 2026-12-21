import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../model/project.dart';
import '../spotify/spotify_api.dart';
import 'theme.dart';

/// Kullanıcının Spotify listelerinden bir parça seçtirir. Yalnızca ad ve sanatçı alınır.
Future<SpotifyTrackRef?> showSpotifyPicker(BuildContext context, SpotifyApi api) {
  return showModalBottomSheet<SpotifyTrackRef>(
    context: context,
    isScrollControlled: true,
    builder: (_) => DefaultTabController(
      length: 2,
      child: FractionallySizedBox(
        heightFactor: .85,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                'Başlık için bir parça seç. Liste ve parça bilgileri Spotify\'dan geliyor; '
                'notaları sen yazarsın, Spotify sesi kullanılmaz.',
                style: TextStyle(color: SazColors.mute),
              ),
            ),
            const TabBar(
              tabs: [
                Tab(text: 'Son çalınanlar'),
                Tab(text: 'Beğenilenler'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _TrackList(load: api.recentlyPlayed),
                  _TrackList(load: api.savedTracks),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TrackList extends StatefulWidget {
  const _TrackList({required this.load});
  final Future<List<SpotifyTrackRef>> Function() load;

  @override
  State<_TrackList> createState() => _TrackListState();
}

class _TrackListState extends State<_TrackList> {
  late Future<List<SpotifyTrackRef>> _f = widget.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<SpotifyTrackRef>>(
      future: _f,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${snap.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: () => setState(() => _f = widget.load()), child: const Text('Tekrar dene')),
                ],
              ),
            ),
          );
        }
        final list = snap.data!;
        if (list.isEmpty) return const Center(child: Text('Bu listede parça yok.'));
        return ListView.builder(
          itemCount: list.length,
          itemBuilder: (context, i) {
            final t = list[i];
            return ListTile(
              title: Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(t.artists, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => Navigator.of(context).pop(t),
              trailing: IconButton(
                tooltip: 'Spotify\'da aç',
                icon: const Icon(Icons.open_in_new),
                onPressed: () => launchUrl(Uri.parse(t.url), mode: LaunchMode.externalApplication),
              ),
            );
          },
        );
      },
    );
  }
}
