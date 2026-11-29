import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dayby/features/auth/mastodon_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Registration verifies the profile, restores the session and signs out',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      var challenge = '';
      var revoked = false;
      final auth = MastodonAuth(
        client: MockClient((request) async {
          expect(request.url.host, 'mastodon.social');
          switch (request.url.path) {
            case '/api/v1/apps':
              expect(request.bodyFields['scopes'], 'profile');
              return http.Response(
                '{"client_id":"id","client_secret":"secret"}',
                200,
              );
            case '/oauth/token':
              if (request.bodyFields['code'] != 'valid') {
                return http.Response('{}', 400);
              }
              final actual = sha256.convert(
                ascii.encode(request.bodyFields['code_verifier']!),
              );
              expect(
                base64Url.encode(actual.bytes).replaceAll('=', ''),
                challenge,
              );
              return http.Response('{"access_token":"approved"}', 200);
            case '/api/v1/accounts/verify_credentials':
              expect(request.headers['Authorization'], 'Bearer approved');
              return http.Response(
                '{"username":"student","display_name":"Student"}',
                200,
              );
            case '/oauth/revoke':
              revoked = true;
              return http.Response('{}', 200);
            default:
              throw StateError(request.url.path);
          }
        }),
      );
      addTearDown(auth.dispose);
      final flow = await auth.begin(language: 'ru');
      expect(flow.url.path, '/oauth/authorize');
      challenge = flow.url.queryParameters['code_challenge']!;
      await expectLater(auth.complete(flow, 'wrong'), throwsStateError);
      expect(await auth.restore(), isNull);
      expect((await auth.complete(flow, 'valid')).name, 'Student');
      expect((await auth.restore())?.handle, '@student@mastodon.social');
      await auth.signOut();
      expect(revoked, isTrue);
      expect(await auth.restore(), isNull);
    },
  );
}
