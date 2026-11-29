import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class MastodonProfile {
  const MastodonProfile(this.handle, this.name);
  final String handle;
  final String name;
}

class MastodonChallenge {
  const MastodonChallenge(
    this.url,
    this.clientId,
    this.clientSecret,
    this.verifier,
  );
  final Uri url;
  final String clientId, clientSecret, verifier;
}

class MastodonAuth {
  MastodonAuth({http.Client? client, FlutterSecureStorage? storage})
    : _client = client ?? http.Client(),
      _storage = storage ?? const FlutterSecureStorage();

  final http.Client _client;
  final FlutterSecureStorage _storage;
  static const _host = 'mastodon.social';
  static const _redirect = 'urn:ietf:wg:oauth:2.0:oob';
  static const _scope = 'profile';
  static const _clientKey = 'dayby.mastodon.client';
  static const _tokenKey = 'dayby.mastodon.token';

  Map<String, dynamic> _data(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Mastodon HTTP ${response.statusCode}');
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<MastodonChallenge> begin({required String language}) async {
    final cached = await _storage.read(key: _clientKey);
    final Map<String, dynamic> app;
    if (cached == null) {
      app = _data(
        await _client
            .post(
              Uri.https(_host, '/api/v1/apps'),
              body: {
                'client_name': 'DayBy',
                'redirect_uris': _redirect,
                'scopes': _scope,
                'website': 'https://github.com/viktemok88/DayBy',
              },
            )
            .timeout(const Duration(seconds: 20)),
      );
      await _storage.write(
        key: _clientKey,
        value: jsonEncode({
          'client_id': app['client_id'] as String,
          'client_secret': app['client_secret'] as String,
        }),
      );
    } else {
      app = jsonDecode(cached) as Map<String, dynamic>;
    }
    final random = Random.secure();
    final verifier = base64Url
        .encode(List.generate(32, (_) => random.nextInt(256)))
        .replaceAll('=', '');
    final challenge = base64Url
        .encode(sha256.convert(ascii.encode(verifier)).bytes)
        .replaceAll('=', '');
    final id = app['client_id'] as String;
    final url = Uri.https(_host, '/oauth/authorize', {
      'client_id': id,
      'scope': _scope,
      'response_type': 'code',
      'redirect_uri': _redirect,
      'code_challenge': challenge,
      'code_challenge_method': 'S256',
      'lang': language,
    });
    return MastodonChallenge(url, id, app['client_secret'] as String, verifier);
  }

  Future<MastodonProfile> complete(
    MastodonChallenge challenge,
    String code,
  ) async {
    final data = _data(
      await _client
          .post(
            Uri.https(_host, '/oauth/token'),
            body: {
              'grant_type': 'authorization_code',
              'client_id': challenge.clientId,
              'client_secret': challenge.clientSecret,
              'redirect_uri': _redirect,
              'code_verifier': challenge.verifier,
              'code': code.trim(),
            },
          )
          .timeout(const Duration(seconds: 20)),
    );
    final token = data['access_token'] as String;
    final profile = await _profile(token);
    await _storage.write(key: _tokenKey, value: token);
    return profile;
  }

  Future<MastodonProfile> _profile(String token) async {
    final response = await _client
        .get(
          Uri.https(_host, '/api/v1/accounts/verify_credentials'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 401) await _storage.delete(key: _tokenKey);
    final body = _data(response);
    final name = body['display_name'] as String;
    final account = body['username'] as String;
    return MastodonProfile('@$account@$_host', name.isEmpty ? account : name);
  }

  Future<MastodonProfile?> restore() async {
    final token = await _storage.read(key: _tokenKey);
    return token == null ? null : _profile(token);
  }

  Future<void> signOut() async {
    final token = await _storage.read(key: _tokenKey);
    final client = await _storage.read(key: _clientKey);
    await _storage.delete(key: _tokenKey);
    if (client == null || token == null) return;
    final app = jsonDecode(client) as Map<String, dynamic>;
    try {
      await _client
          .post(
            Uri.https(_host, '/oauth/revoke'),
            body: {
              'client_id': app['client_id'] as String,
              'client_secret': app['client_secret'] as String,
              'token': token,
            },
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Local sign-out also works when the provider is offline.
    }
  }

  void dispose() => _client.close();
}
