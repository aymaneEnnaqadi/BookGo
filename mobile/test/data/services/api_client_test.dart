import 'dart:convert';
import 'dart:typed_data';

import 'package:bookgo/data/services/api_client.dart';
import 'package:bookgo/domain/models/app_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._respond);

  final ResponseBody Function() _respond;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return _respond();
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Dio _dio(_FakeAdapter adapter, {List<String>? refusedTokens}) =>
    Dio(BaseOptions(baseUrl: 'http://test/api/v1'))
      ..httpClientAdapter = adapter
      ..interceptors.add(
        AuthInterceptor(
          FakeTokenStorage(token: 'jwt'),
          onTokenRefused: (token) async => refusedTokens?.add(token),
        ),
      );

void main() {
  group('AuthInterceptor', () {
    test('sends the token on protected routes', () async {
      final adapter = _FakeAdapter(() => _json(200, {}));
      await _dio(adapter).get<Object?>('/users/me');
      expect(adapter.lastRequest!.headers['Authorization'], 'Bearer jwt');
      expect(adapter.lastRequest!.uri.path, '/api/v1/users/me');
    });

    test('does not send the token on public auth routes', () async {
      final adapter = _FakeAdapter(() => _json(200, {}));
      await _dio(adapter).post<Object?>('/auth/login');
      expect(adapter.lastRequest!.headers, isNot(contains('Authorization')));
    });
  });

  group('refused token', () {
    Future<List<String>> tokensRefusedBy(int status, String path) async {
      final refused = <String>[];
      final dio = _dio(
        _FakeAdapter(() => _json(status, {})),
        refusedTokens: refused,
      );
      await expectLater(dio.get<Object?>(path), throwsA(isA<DioException>()));
      return refused;
    }

    test('is reported on 401', () async {
      expect(await tokensRefusedBy(401, '/users/me'), ['jwt']);
    });

    test('is not reported for a wrong password or a missing right', () async {
      expect(await tokensRefusedBy(401, '/auth/login'), isEmpty);
      expect(await tokensRefusedBy(403, '/users/me'), isEmpty);
    });
  });

  group('guardApiCall', () {
    Future<AppException> failWith(ResponseBody Function() respond) async {
      try {
        await guardApiCall(
          () => _dio(_FakeAdapter(respond)).get<Object?>('/books'),
        );
      } on AppException catch (e) {
        return e;
      }
      fail('Expected an AppException');
    }

    test('keeps the server code, message and field errors', () async {
      final error = await failWith(
        () => _json(400, {
          'code': 'VALIDATION_ERROR',
          'message': 'Données invalides.',
          'fieldErrors': [
            {'field': 'email', 'message': 'Email invalide.'},
          ],
          'traceId': 'id',
        }),
      );
      expect(error.code, 'VALIDATION_ERROR');
      expect(error.message, 'Données invalides.');
      expect(error.fieldErrors, {'email': 'Email invalide.'});
    });

    test('handles a body outside the agreed format', () async {
      final error = await failWith(
        () => ResponseBody.fromString('<html>Bad gateway</html>', 502),
      );
      expect(error.code, AppException.unknownCode);
    });

    test('reports a missing response as a network error', () async {
      final error = await failWith(() => throw Exception('unreachable'));
      expect(error.code, AppException.networkCode);
    });
  });
}
