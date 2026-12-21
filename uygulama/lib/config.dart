/// Uygulama ayarları. Spotify Client ID'yi koda yazmak yerine çalıştırırken ver:
///
///   flutter run --dart-define=SPOTIFY_CLIENT_ID=senin_client_id
///
/// ya da `spotify.json` dosyasıyla: `--dart-define-from-file=spotify.json`.
/// Client Secret GEREKMEZ ve uygulamaya asla konmaz (PKCE kullanılıyor).
class AppConfig {
  static const String appName = 'Perde';

  /// Uygulamanın sitesi (gizlilik politikası ve destek sayfası burada olmalı).
  static const String website = 'https://perde.dorlion.tech';

  static const String spotifyClientId = String.fromEnvironment('SPOTIFY_CLIENT_ID');

  /// Spotify panosunda "Redirect URIs" kısmına birebir aynısı eklenmeli.
  /// Şemayı değiştirirsen AndroidManifest.xml içindeki CallbackActivity'yi de değiştir.
  static const String spotifyCallbackScheme = 'tech.dorlion.perde';
  static const String spotifyRedirectUri = '$spotifyCallbackScheme://spotify-callback';

  /// Yalnızca gereken izinler: son çalınanlar ve beğenilen şarkılar listesi.
  static const List<String> spotifyScopes = ['user-read-recently-played', 'user-library-read'];

  static bool get spotifyConfigured => spotifyClientId.isNotEmpty;
}
