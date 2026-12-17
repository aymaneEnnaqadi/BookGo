import 'dart:convert';
import 'dart:typed_data';

import 'package:bookgo/data/repositories/account_repository.dart';
import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/data/services/api_client.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/domain/models/session.dart';
import 'package:bookgo/domain/models/user.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fakes.dart';

const _user = {
  'id': '10000000-0000-4000-8000-000000000001',
  'fullName': 'Salma Bennani',
  'email': 'salma.bennani@example.com',
  'phone': '+212661234567',
  'roles': ['MEMBER', 'DRIVER'],
  'status': 'ACTIVE',
};

/// Replaces the network below dio, with the answers of the API contract.
class _Server implements HttpClientAdapter {
  (int, Object) answer = (200, _user);
  late RequestOptions request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString(
      jsonEncode(answer.$2),
      answer.$1,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Server server;
  late FakeTokenStorage storage;
  late ProviderContainer container;

  AccountRepository accounts() => container.read(accountRepositoryProvider);
  Session session() => container.read(sessionRepositoryProvider);

  setUp(() {
    server = _Server();
    storage = FakeTokenStorage();
    container = ProviderContainer(
      overrides: [tokenStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(container.dispose);
    container.read(dioProvider).httpClientAdapter = server;
  });

  Future<void> signIn() => container
      .read(sessionRepositoryProvider.notifier)
      .start(token: 'jwt', email: 'salma.bennani@example.com');

  test('register sends the fields of the contract', () async {
    server.answer = (201, _user);

    await accounts().register(
      fullName: 'Salma Bennani',
      email: 'salma.bennani@example.com',
      phone: '0661234567',
      password: 'motdepasse',
    );

    expect(server.request.method, 'POST');
    expect(server.request.uri.path, '/api/v1/auth/register');
    expect(server.request.data, {
      'fullName': 'Salma Bennani',
      'email': 'salma.bennani@example.com',
      'phone': '0661234567',
      'password': 'motdepasse',
    });
    expect(session().isSignedIn, isFalse);
  });

  test('login opens and saves the session', () async {
    server.answer = (
      200,
      {
        'accessToken': 'jwt',
        'tokenType': 'Bearer',
        'expiresInSeconds': 10800,
        'user': _user,
      },
    );

    await accounts().login(email: 'Salma', password: 'motdepasse');

    expect(server.request.uri.path, '/api/v1/auth/login');
    expect(session().isSignedIn, isTrue);
    expect(storage.token, 'jwt');
    expect(storage.email, 'salma.bennani@example.com');
  });

  test('a refused login opens no session', () async {
    server.answer = (
      401,
      {
        'code': 'INVALID_CREDENTIALS',
        'message': 'Email ou mot de passe incorrect.',
        'fieldErrors': <Object>[],
        'traceId': 'id',
      },
    );

    await expectLater(
      accounts().login(email: 'a', password: 'b'),
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          'INVALID_CREDENTIALS',
        ),
      ),
    );
    expect(session().status, SessionStatus.signedOut);
  });

  test('getProfile turns the API model into a user', () async {
    await signIn();

    final user = await accounts().getProfile();

    expect(server.request.headers['Authorization'], 'Bearer jwt');
    expect(user.fullName, 'Salma Bennani');
    expect(user.roles, {UserRole.member, UserRole.driver});
  });

  test('updateProfile remembers the new email', () async {
    await signIn();
    server.answer = (200, {..._user, 'email': 'nouveau@example.com'});

    await accounts().updateProfile(
      fullName: 'Salma Bennani',
      email: 'nouveau@example.com',
      phone: '+212661234567',
    );

    expect(server.request.method, 'PUT');
    expect(storage.email, 'nouveau@example.com');
    expect(session().isSignedIn, isTrue);
  });

  test('a refused token ends the session but keeps the email', () async {
    await signIn();
    server.answer = (
      401,
      {
        'code': 'UNAUTHENTICATED',
        'message': 'Votre session a expiré. Reconnectez-vous.',
      },
    );

    await expectLater(accounts().getProfile(), throwsA(isA<AppException>()));

    expect(session().status, SessionStatus.expired);
    expect(session().email, 'salma.bennani@example.com');
    expect(storage.token, isNull);
  });

  test('a late answer to an old token does not end the new session', () async {
    await signIn();

    await container.read(sessionRepositoryProvider.notifier).expire('old');

    expect(session().isSignedIn, isTrue);
    expect(storage.token, 'jwt');
  });

  test('logout forgets the token and the email', () async {
    await signIn();

    await accounts().logout();

    expect(session().status, SessionStatus.signedOut);
    expect(storage.token, isNull);
    expect(storage.email, isNull);
  });

  test('reconnect forgets the token but keeps the email', () async {
    await signIn();

    await accounts().reconnect();

    expect(session().status, SessionStatus.signedOut);
    expect(session().email, 'salma.bennani@example.com');
    expect(storage.token, isNull);
    expect(storage.email, 'salma.bennani@example.com');
  });

  test('the token gives the user and the roles', () async {
    Future<void> start(String token) => container
        .read(sessionRepositoryProvider.notifier)
        .start(token: token, email: 'salma.bennani@example.com');

    await start(salmaDriverToken);
    expect(session().userId, salma.id);
    expect(session().roles, {UserRole.member, UserRole.driver});
    expect(session().isDriver, isTrue);

    await container
        .read(sessionRepositoryProvider.notifier)
        .changeEmail('nouveau@example.com');
    expect(session().isDriver, isTrue);

    for (final token in [salmaToken, 'jwt', 'a.b.c', 'e30.e30.e30']) {
      await start(token);
      expect(session().isDriver, isFalse, reason: token);
      expect(session().isSignedIn, isTrue, reason: token);
    }
  });

  group('restore', () {
    test('opens the saved session', () async {
      storage
        ..token = 'jwt'
        ..email = 'salma.bennani@example.com';
      await container.read(sessionRepositoryProvider.notifier).restore();
      expect(session().isSignedIn, isTrue);
      expect(session().email, 'salma.bennani@example.com');
    });

    test('keeps the driver space open', () async {
      storage.token = salmaDriverToken;
      await container.read(sessionRepositoryProvider.notifier).restore();
      expect(session().isDriver, isTrue);
    });

    test('asks to log in when the storage cannot be read', () async {
      final broken = ProviderContainer(
        overrides: [tokenStorageProvider.overrideWithValue(_BrokenStorage())],
      );
      addTearDown(broken.dispose);
      await broken.read(sessionRepositoryProvider.notifier).restore();
      expect(broken.read(sessionRepositoryProvider).isSignedIn, isFalse);
    });
  });
}

class _BrokenStorage extends FakeTokenStorage {
  @override
  Future<String?> read() => throw Exception('cannot decrypt');
}
