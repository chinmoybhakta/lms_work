import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:learn_relay/core/network/rest_api.dart';
import 'package:learn_relay/core/services/local_storage_services/secure_storage_service.dart';
import 'package:learn_relay/core/utils/json.dart';

void main() {
  test(
    'registration and Google sign-in send their documented payloads',
    () async {
      final requests = <http.Request>[];
      final api = RestApi(
        client: _FakeClient((request) async {
          requests.add(request as http.Request);
          return _response(_authEnvelope);
        }),
        vault: _MemoryVault(),
        baseUrl: 'https://api.test/api/v1',
      );
      addTearDown(api.close);

      await api.register('A Student', 'student@example.test', 'password123');
      expect(requests.last.url.path, '/api/v1/auth/register');
      expect(jsonDecode(requests.last.body), {
        'name': 'A Student',
        'email': 'student@example.test',
        'password': 'password123',
        'deviceName': 'LearnRelay',
      });

      await api.loginWithGoogle('google-id-token');
      expect(requests.last.url.path, '/api/v1/auth/google');
      expect(jsonDecode(requests.last.body), {
        'idToken': 'google-id-token',
        'deviceName': 'LearnRelay',
      });
    },
  );

  test('password recovery sends the documented request fields', () async {
    final requests = <http.Request>[];
    final api = RestApi(
      client: _FakeClient((request) async {
        requests.add(request as http.Request);
        return _response({'success': true, 'data': null});
      }),
      vault: _MemoryVault(),
      baseUrl: 'https://api.test/api/v1',
    );
    addTearDown(api.close);

    await api.requestPasswordReset('student@example.test');
    await api.resetPassword(
      'student@example.test',
      '123456',
      'new-password-123',
    );

    expect(requests[0].url.path, '/api/v1/auth/forgot-password');
    expect(jsonDecode(requests[0].body), {'email': 'student@example.test'});
    expect(requests[1].url.path, '/api/v1/auth/reset-password');
    expect(jsonDecode(requests[1].body), {
      'email': 'student@example.test',
      'code': '123456',
      'newPassword': 'new-password-123',
    });
  });

  test(
    'sessions are decoded and logout-all clears the saved session',
    () async {
      final requests = <http.Request>[];
      final vault = _MemoryVault();
      final api = RestApi(
        client: _FakeClient((request) async {
          final httpRequest = request as http.Request;
          requests.add(httpRequest);
          if (httpRequest.url.path.endsWith('/auth/login')) {
            return _response(_authEnvelope);
          }
          if (httpRequest.url.path.endsWith('/auth/sessions')) {
            return _response({
              'success': true,
              'data': [
                {
                  'id': 'session-id',
                  'deviceName': 'Browser',
                  'createdAt': '2026-01-01T00:00:00Z',
                  'lastUsedAt': '2026-01-02T00:00:00Z',
                  'expiresAt': '2026-02-01T00:00:00Z',
                  'isCurrent': true,
                },
              ],
            });
          }
          if (httpRequest.url.path.endsWith('/auth/logout-all')) {
            return http.Response('', 204);
          }
          throw StateError('Unexpected API request: ${httpRequest.url.path}');
        }),
        vault: vault,
        baseUrl: 'https://api.test/api/v1',
      );
      addTearDown(api.close);

      await api.login('student@example.test', 'password123');
      final sessions = await api.sessions();
      expect(sessions, hasLength(1));
      expect(sessions.single['isCurrent'], isTrue);
      expect(requests.last.headers['authorization'], 'Bearer access-token');

      await api.logoutAll();
      expect(requests.last.url.path, '/api/v1/auth/logout-all');
      expect(requests.last.headers['authorization'], 'Bearer access-token');
      expect(api.session, isNull);
      expect(vault.value, isNull);
    },
  );
}

final _authEnvelope = {
  'success': true,
  'data': {
    'user': {'id': 'student-id', 'role': 'student'},
    'accessToken': 'access-token',
    'refreshToken': 'refresh-token',
    'accessTokenExpiresAt': '2026-01-02T00:00:00Z',
    'sessionId': 'session-id',
  },
};

class _MemoryVault implements SessionVault {
  J? value;

  @override
  Future<J?> read() async => value;

  @override
  Future<void> write(J data) async => value = data;

  @override
  Future<void> clear() async => value = null;
}

class _FakeClient extends http.BaseClient {
  _FakeClient(this.handle);
  final Future<http.Response> Function(http.BaseRequest request) handle;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await handle(request);
    return http.StreamedResponse(
      Stream<List<int>>.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}

http.Response _response(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);
