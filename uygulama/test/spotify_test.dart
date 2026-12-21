import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perde_perde/config.dart';
import 'package:perde_perde/spotify/pkce.dart';
import 'package:perde_perde/spotify/spotify_api.dart';
import 'package:perde_perde/spotify/spotify_auth.dart';

void main() {
  test('PKCE doğrulayıcı RFC 7636 kurallarına uyar', () {
    final v = randomVerifier();
    expect(v.length, inInclusiveRange(43, 128));
    expect(RegExp(r'^[A-Za-z0-9\-._~]+$').hasMatch(v), isTrue);
  });

  test('S256 challenge: Python hashlib ile ayrıca hesaplanan değer', () {
    expect(
      codeChallengeS256('dBjftJeZ4CVP-mJ92K27uhbUJU1p1r_wW1gFWFOEjXk'),
      'ngF5GsXcbwljx6u133FFr3Xht9xooA_DuaX_3QwODtc',
    );
    final c = codeChallengeS256('abc');
    expect(c.contains('='), isFalse);
    expect(base64Url.decode('$c='), sha256.convert(ascii.encode('abc')).bytes);
  });

  test('yetkilendirme adresi', () {
    final u = SpotifyAuth.authorizeUrl(clientId: 'cid', challenge: 'ch', state: 'st');
    expect(u.host, 'accounts.spotify.com');
    expect(u.path, '/authorize');
    expect(u.queryParameters['response_type'], 'code');
    expect(u.queryParameters['code_challenge_method'], 'S256');
    expect(u.queryParameters['redirect_uri'], AppConfig.spotifyRedirectUri);
    expect(u.queryParameters['scope'], 'user-read-recently-played user-library-read');
    expect(u.queryParameters.containsKey('client_secret'), isFalse);
  });

  test('parça listesi çözümlenir, tekrarlar ve tuhaf bağlantılar atılır', () {
    final j = {
      'items': [
        {
          'track': {
            'id': 'a',
            'name': 'Bir',
            'artists': [
              {'name': 'X'},
              {'name': 'Y'},
            ],
            'external_urls': {'spotify': 'https://open.spotify.com/track/a'},
          },
        },
        {
          'track': {
            'id': 'a',
            'name': 'Bir',
            'artists': [],
            'external_urls': {'spotify': 'https://open.spotify.com/track/a'},
          },
        },
        {
          'track': {
            'id': 'b',
            'name': 'İki',
            'artists': [],
            'external_urls': {'spotify': 'https://baska.example/b'},
          },
        },
        {'track': null},
      ],
    };
    final t = SpotifyApi.parseTracks(j);
    expect(t.length, 1);
    expect(t.single.artists, 'X, Y');
  });
}
