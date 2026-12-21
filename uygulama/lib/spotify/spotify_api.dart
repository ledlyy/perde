import 'dart:convert';

import 'package:http/http.dart' as http;

import '../model/project.dart';
import 'spotify_auth.dart';

class SpotifyApiException implements Exception {
  SpotifyApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class SpotifyProfile {
  const SpotifyProfile(this.id, this.displayName);
  final String id;
  final String displayName;
}

/// Spotify Web API'den yalnızca profil ve parça listeleri okunur.
/// Spotify ses dosyası çalınmaz, indirilmez, videoya eklenmez.
class SpotifyApi {
  SpotifyApi(this._auth, {http.Client? client}) : _http = client ?? http.Client();
  final SpotifyAuth _auth;
  final http.Client _http;

  Future<dynamic> _get(String path, [Map<String, String>? q]) async {
    final token = await _auth.accessToken();
    if (token == null) throw SpotifyApiException('Spotify hesabı bağlı değil.');
    final r = await _http.get(Uri.https('api.spotify.com', path, q), headers: {'Authorization': 'Bearer $token'});
    switch (r.statusCode) {
      case 200:
        return jsonDecode(r.body);
      case 401:
        await _auth.logout();
        throw SpotifyApiException('Spotify oturumu sona erdi. Yeniden bağlan.');
      case 403:
        throw SpotifyApiException(
          'Spotify bu hesaba izin vermedi. Uygulama Personal katmandaysa hesabın Spotify panosundaki kullanıcı listesine eklenmesi gerekir.',
        );
      case 429:
        final quota = r.body.contains('QUOTA_EXCEEDED');
        throw SpotifyApiException(
          quota
              ? 'Spotify kullanım kotası doldu. Bir süre sonra tekrar dene.'
              : 'Spotify çok sık istek aldı. ${r.headers['retry-after'] ?? 'Birkaç'} saniye sonra tekrar dene.',
        );
      default:
        throw SpotifyApiException('Spotify yanıt vermedi (${r.statusCode}).');
    }
  }

  Future<SpotifyProfile> me() async {
    final j = await _get('/v1/me') as Map<String, dynamic>;
    return SpotifyProfile('${j['id']}', '${j['display_name'] ?? j['id']}');
  }

  Future<List<SpotifyTrackRef>> recentlyPlayed() async =>
      _tracks(await _get('/v1/me/player/recently-played', {'limit': '30'}));

  Future<List<SpotifyTrackRef>> savedTracks() async => _tracks(await _get('/v1/me/tracks', {'limit': '30'}));

  static List<SpotifyTrackRef> parseTracks(dynamic j) => _tracks(j);

  static List<SpotifyTrackRef> _tracks(dynamic j) {
    final seen = <String>{};
    final out = <SpotifyTrackRef>[];
    for (final item in (j['items'] as List? ?? const [])) {
      final t = item is Map ? item['track'] : null;
      if (t is! Map || t['id'] == null || !seen.add('${t['id']}')) continue;
      final url = (t['external_urls'] as Map?)?['spotify'];
      if (url is! String || !url.startsWith('https://open.spotify.com/')) continue;
      out.add(
        SpotifyTrackRef(
          id: '${t['id']}',
          name: '${t['name']}',
          artists: ((t['artists'] as List?) ?? const []).map((a) => '${a['name']}').join(', '),
          url: url,
        ),
      );
    }
    return out;
  }
}
