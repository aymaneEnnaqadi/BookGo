import 'dart:async';

import 'package:bookgo/data/models/auth_model.dart';
import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/data/services/account_api.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/ui/core/forms/form_view_model.dart';
import 'package:bookgo/ui/features/auth/view_models/login_view_model.dart';
import 'package:bookgo/ui/features/auth/view_models/register_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';

void main() {
  late FakeAccountApi api;
  late ProviderContainer container;

  setUp(() {
    api = FakeAccountApi();
    container = ProviderContainer(
      overrides: [
        accountApiProvider.overrideWithValue(api),
        tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
      ],
    );
    addTearDown(container.dispose);
  });

  bool isSignedIn() => container.read(sessionRepositoryProvider).isSignedIn;

  group('login', () {
    late LoginViewModel viewModel;
    FormStatus form() => container.read(loginViewModelProvider);

    setUp(() {
      container.listen(loginViewModelProvider, (_, _) {});
      viewModel = container.read(loginViewModelProvider.notifier);
    });

    test('names the empty fields without calling the server', () async {
      expect(await viewModel.login(email: ' ', password: ''), isFalse);
      expect(form().fieldErrors.keys, ['email', 'password']);
      expect(api.calls, isEmpty);

      viewModel.clearError('email');
      expect(form().fieldErrors.keys, ['password']);
    });

    test('sends only once', () async {
      final answer = Completer<AuthModel>();
      api.onLogin = () => answer.future;

      final first = viewModel.login(email: 'a@b.ma', password: 'motdepasse');
      expect(form().isSending, isTrue);
      expect(await viewModel.login(email: 'a@b.ma', password: 'x'), isFalse);
      answer.complete(const AuthModel(accessToken: 'jwt', user: salma));

      expect(await first, isTrue);
      expect(api.calls, hasLength(1));
      expect(isSignedIn(), isTrue);
    });

    test('shows one message for wrong credentials', () async {
      api.onLogin = () => throw const AppException(
        code: 'INVALID_CREDENTIALS',
        message: 'Email ou mot de passe incorrect.',
      );

      expect(await viewModel.login(email: 'a@b.ma', password: 'x'), isFalse);

      expect(form().isSending, isFalse);
      expect(form().message, 'Email ou mot de passe incorrect.');
      expect(form().fieldErrors, isEmpty);
    });
  });

  group('register', () {
    late RegisterViewModel viewModel;
    FormStatus form() => container.read(registerViewModelProvider);

    setUp(() {
      container.listen(registerViewModelProvider, (_, _) {});
      viewModel = container.read(registerViewModelProvider.notifier);
    });

    Future<bool> register({String password = 'motdepasse'}) =>
        viewModel.register(
          fullName: 'Salma Bennani',
          email: 'salma.bennani@example.com',
          phone: '0661234567',
          password: password,
        );

    test('creates the account, then logs in', () async {
      expect(await register(), isTrue);
      expect(api.calls, [
        'register Salma Bennani, salma.bennani@example.com, 0661234567, '
            'motdepasse',
        'login salma.bennani@example.com, motdepasse',
      ]);
      expect(isSignedIn(), isTrue);
    });

    test('checks the fields before sending', () async {
      expect(await register(password: 'court'), isFalse);
      expect(form().fieldErrors.keys, ['password']);
      expect(api.calls, isEmpty);
    });

    test('puts an email already used under its field', () async {
      api.onRegister = () => throw emailTaken;
      expect(await register(), isFalse);
      expect(form().fieldErrors, {'email': emailTaken.message});
      expect(form().errorCode, FormStatus.emailAlreadyExists);
      expect(form().message, isNull);
    });

    test('shows the fields refused by the server', () async {
      api.onRegister = () => throw const AppException(
        code: 'VALIDATION_ERROR',
        message: 'Certains champs sont invalides.',
        fieldErrors: {'phone': 'Le numéro de téléphone est invalide.'},
      );
      expect(await register(), isFalse);
      expect(form().fieldErrors.keys, ['phone']);
    });

    test('succeeds when only the login that follows fails', () async {
      api.onLogin = () => throw networkError;
      expect(await register(), isTrue);
      expect(isSignedIn(), isFalse);
    });
  });
}
