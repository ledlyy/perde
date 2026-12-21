import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import 'pkce.dart';

class SpotifyAuthException implements Exception {
  SpotifyAuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class SpotifyTokens {
  const SpotifyTokens(this.accessToken, this.refreshToken, this.expiresAt);
  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  bool get expired => DateTime.now().isAfter(expiresAt.subtract(const Duration(seconds: 60)));

  String encode() => jsonEncode({'a': accessToken, 'r': refreshToken, 'e': expiresAt.toIso8601String()});
  static SpotifyTokens? decode(String? s) {
    if (s == null) return null;
    try {
      final j = jsonDecode(s);
      return SpotifyTokens(j['a'], j['r'], DateTime.parse(j['e']));
    } catch (_) {
      return null;
    }
  }
}

/// Spotify girişi: Authorization Code + PKCE. Client Secret kullanılmaz.
/// Jetonlar cihazın güvenli deposunda (iOS Keychain, Android Keystore) tutulur.
class SpotifyAuth {
  SpotifyAuth({http.Client? client, FlutterSecureStorage? storage})
    : _http = client ?? http.Client(),
      _store = storage ?? const FlutterSecureStorage();

  static const _key = 'spotify_tokens';
  static final Uri _authorize = Uri.https('accounts.spotify.com', '/authorize');
  static final Uri _token = Uri.https('accounts.spotify.com', '/api/token');

  final http.Client _http;
  final FlutterSecureStorage _store;
  SpotifyTokens? _tokens;

  Future<bool> get isLoggedIn async => (await _load()) != null;

  Future<SpotifyTokens?> _load() async => _tokens ??= SpotifyTokens.decode(await _store.read(key: _key));

  Future<void> _save(SpotifyTokens t) async {
    _tokens = t;
    await _store.write(key: _key, value: t.encode());
  }

  /// Yetkilendirme adresi (test edilebilsin diye ayrı).
  static Uri authorizeUrl({required String clientId, required String challenge, required String state}) =>
      _authorize.replace(
        queryParameters: {
          'client_id': clientId,
          'response_type': 'code',
          'redirect_uri': AppConfig.spotifyRedirectUri,
          'code_challenge_method': 'S256',
          'code_challenge': challenge,
          'state': state,
          'scope': AppConfig.spotifyScopes.join(' '),
        },
      );

  Future<void> login() async {
    if (!AppConfig.spotifyConfigured) {
      throw SpotifyAuthException('Spotify Client ID ayarlanmamış. README\'deki adımlara bak.');
    }
    final verifier = randomVerifier();
    final state = randomVerifier(24);
    final url = authorizeUrl(clientId: AppConfig.spotifyClientId, challenge: codeChallengeS256(verifier), state: state);
    final String result;
    try {
      result = await FlutterWebAuth2.authenticate(
        url: url.toString(),
        callbackUrlScheme: AppConfig.spotifyCallbackScheme,
      );
    } catch (e) {
      throw SpotifyAuthException('Giriş tamamlanmadı.');
    }
    final q = Uri.parse(result).queryParameters;
    if (q['state'] != state) throw SpotifyAuthException('Giriş doğrulanamadı (state uyuşmuyor).');
    if (q['error'] != null) {
      throw SpotifyAuthException(
        q['error'] == 'access_denied' ? 'Spotify izni verilmedi.' : 'Spotify hatası: ${q['error']}',
      );
    }
    final code = q['code'];
    if (code == null) throw SpotifyAuthException('Spotify kod döndürmedi.');
    await _save(
      await _exchange({
        'grant_type': 'authorization_code',
        'code': code,
        'redirect_uri': AppConfig.spotifyRedirectUri,
        'client_id': AppConfig.spotifyClientId,
        'code_verifier': verifier,
      }),
    );
  }

  Future<SpotifyTokens> _exchange(Map<String, String> body, {String? oldRefresh}) async {
    final r = await _http.post(_token, headers: {'Content-Type': 'application/x-www-form-urlencoded'}, body: body);
    if (r.statusCode != 200) {
      throw SpotifyAuthException('Spotify oturumu açılamadı (${r.statusCode}).');
    }
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    return SpotifyTokens(
      j['access_token'] as String,
      (j['refresh_token'] as String?) ?? oldRefresh ?? '',
      DateTime.now().add(Duration(seconds: (j['expires_in'] as num?)?.toInt() ?? 3600)),
    );
  }

  /// Geçerli erişim jetonu; süresi dolduysa yeniler. Giriş yoksa null.
  Future<String?> accessToken() async {
    final t = await _load();
    if (t == null) return null;
    if (!t.expired) return t.accessToken;
    if (t.refreshToken.isEmpty) {
      await logout();
      return null;
    }
    try {
      final n = await _exchange({
        'grant_type': 'refresh_token',
        'refresh_token': t.refreshToken,
        'client_id': AppConfig.spotifyClientId,
      }, oldRefresh: t.refreshToken);
      await _save(n);
      return n.accessToken;
    } on SpotifyAuthException {
      await logout();
      return null;
    }
  }

  /// Bu cihazdaki Spotify jetonlarını siler.
  Future<void> logout() async {
    _tokens = null;
    await _store.delete(key: _key);
  }
}
