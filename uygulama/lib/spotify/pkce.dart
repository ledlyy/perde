import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

const _chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

/// RFC 7636: 43–128 karakter, ayrılmamış karakterler.
String randomVerifier([int length = 64, Random? random]) {
  final r = random ?? Random.secure();
  return List.generate(length, (_) => _chars[r.nextInt(_chars.length)]).join();
}

String codeChallengeS256(String verifier) =>
    base64Url.encode(sha256.convert(ascii.encode(verifier)).bytes).replaceAll('=', '');
