import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class PkcePair {
  const PkcePair({
    required this.codeVerifier,
    required this.codeChallenge,
    this.method = 'S256',
  });

  final String codeVerifier;
  final String codeChallenge;
  final String method;
}

class PkceService {
  const PkceService();

  String generateCodeVerifier({Random? random}) {
    final source = random ?? Random.secure();
    final bytes = List<int>.generate(32, (_) => source.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  String generateCodeChallenge(String codeVerifier) {
    final digest = sha256.convert(utf8.encode(codeVerifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }

  PkcePair generatePair({Random? random}) {
    final verifier = generateCodeVerifier(random: random);
    return PkcePair(
      codeVerifier: verifier,
      codeChallenge: generateCodeChallenge(verifier),
    );
  }
}
