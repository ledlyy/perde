/// Spotify'dan seçilen parçanın bilgisi (yalnızca başlık ve geri bağlantı).
class SpotifyTrackRef {
  const SpotifyTrackRef({required this.id, required this.name, required this.artists, required this.url});
  final String id;
  final String name;
  final String artists;
  final String url;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'artists': artists, 'url': url};
  static SpotifyTrackRef? fromJson(Object? j) {
    if (j is! Map) return null;
    final url = j['url'];
    if (url is! String || !url.startsWith('https://open.spotify.com/')) return null;
    return SpotifyTrackRef(
      id: '${j['id'] ?? ''}',
      name: '${j['name'] ?? ''}',
      artists: '${j['artists'] ?? ''}',
      url: url,
    );
  }
}

class SazProject {
  const SazProject({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.tempo = 116,
    this.repeats = 1,
    this.drone = true,
    required this.notation,
    required this.updatedAt,
    this.spotify,
  });

  final String id;
  final String title;
  final String subtitle;

  /// Dörtlük / dakika.
  final int tempo;
  final int repeats;

  /// Ölçü başlarında boş tellerden dem.
  final bool drone;
  final String notation;
  final DateTime updatedAt;
  final SpotifyTrackRef? spotify;

  /// Bir sekizliğin süresi, saniye.
  double get eighthSeconds => 30 / tempo;

  SazProject copyWith({
    String? title,
    String? subtitle,
    int? tempo,
    int? repeats,
    bool? drone,
    String? notation,
    DateTime? updatedAt,
    SpotifyTrackRef? spotify,
    bool clearSpotify = false,
  }) => SazProject(
    id: id,
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    tempo: tempo ?? this.tempo,
    repeats: repeats ?? this.repeats,
    drone: drone ?? this.drone,
    notation: notation ?? this.notation,
    updatedAt: updatedAt ?? this.updatedAt,
    spotify: clearSpotify ? null : (spotify ?? this.spotify),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'tempo': tempo,
    'repeats': repeats,
    'drone': drone,
    'notation': notation,
    'updatedAt': updatedAt.toIso8601String(),
    if (spotify != null) 'spotify': spotify!.toJson(),
  };

  static SazProject fromJson(Map<String, dynamic> j) => SazProject(
    id: '${j['id']}',
    title: '${j['title'] ?? ''}',
    subtitle: '${j['subtitle'] ?? ''}',
    tempo: ((j['tempo'] as num?) ?? 116).toInt().clamp(40, 240),
    repeats: ((j['repeats'] as num?) ?? 1).toInt().clamp(1, 8),
    drone: j['drone'] != false,
    notation: '${j['notation'] ?? ''}',
    updatedAt: DateTime.tryParse('${j['updatedAt']}') ?? DateTime.now(),
    spotify: SpotifyTrackRef.fromJson(j['spotify']),
  );
}

/// Örnek ezgi: Dere Geliyor Dere, anonim türkü, 9/8 karşılama, uşşak (Si = alt telin 2. perdesi).
SazProject demoProject() => SazProject(
  id: 'ornek-dere-geliyor-dere',
  title: 'Dere Geliyor Dere',
  subtitle: 'Anonim türkü · saz ile nota nota',
  tempo: 116,
  repeats: 2,
  drone: true,
  notation: '7 10 10 10 10/2 7 4/2 | 10 7 7/2 4 7 2 0/2 | 2 4 7 10 7/2 2 4/2 | 2 0 0/2 0/2 -/3 |',
  updatedAt: DateTime.now(),
);
