@TestOn('mac-os')
library;

import 'dart:async';

import 'package:bookgo/data/models/user_model.dart';
import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/pump_app.dart';

// Pictures of S01 to S03, to compare with docs/design/screens/. They are drawn
// on macOS: another system draws the text slightly differently.
// After a wanted change: flutter test --update-goldens test/ui/goldens

const _fatima = UserModel(
  id: '10000000-0000-4000-8000-000000000002',
  fullName: 'Fatima-Zahra El Idrissi Benjelloun',
  email: 'fatimazahra.elidrissi@example.com',
  phone: '+212661234567',
  roles: ['MEMBER'],
);

const _formats = {
  '360': (Size(360, 780), 1.0),
  '412': (Size(412, 915), 1.0),
  '360-texte-200': (Size(360, 780), 2.0),
};

typedef _Steps = Future<void> Function(
  WidgetTester tester,
  ProviderContainer container,
);

void _golden(
  String name, {
  bool signedIn = false,
  void Function(FakeAccountApi api)? server,
  _Steps? steps,
  bool isAnimated = false,
}) {
  for (final MapEntry(key: format, value: (size, scale)) in _formats.entries) {
    testWidgets('$name at $format', (tester) async {
      final api = FakeAccountApi()..onGetProfile = () async => _fatima;
      server?.call(api);
      final container = await pumpApp(
        tester,
        api: api,
        storage: FakeTokenStorage(
          token: signedIn ? 'jwt' : null,
          email: signedIn ? salma.email : null,
        ),
        size: size,
        textScale: scale,
      );
      await tester.pump(const Duration(seconds: 1));
      await steps?.call(tester, container);
      if (isAnimated) {
        await tester.pump(const Duration(milliseconds: 600));
      } else {
        await tester.pumpAndSettle();
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('images/$name-$format.png'),
      );
    });
  }
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pump();
}

Future<void> _login(WidgetTester tester, ProviderContainer _) async {
  await fill(tester, {
    'Adresse email': salma.email,
    'Mot de passe': 'motdepasse',
  });
  await _tap(tester, 'Se connecter');
}

_Steps _register([Map<String, String>? values]) => (tester, container) async {
  container.read(appRouterProvider).go(AppRoutes.register);
  await tester.pumpAndSettle();
  await fill(
    tester,
    values ??
        {
          'Nom complet': 'Salma Bennani',
          'Adresse email': salma.email,
          'Téléphone': '06 61 23 45 67',
          'Mot de passe': 'motdepasse',
        },
  );
  await _tap(tester, 'Créer mon compte');
};

Future<void> _edit(WidgetTester tester, ProviderContainer container) async {
  container.read(appRouterProvider).go(AppRoutes.editProfile);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester, ProviderContainer container) async {
  await _edit(tester, container);
  await _tap(tester, 'Enregistrer');
}

void main() {
  final never = Completer<Never>().future;

  _golden('S01-normal');
  _golden(
    'S01-champs-vides',
    steps: (tester, _) => _tap(tester, 'Se connecter'),
  );
  _golden(
    'S01-envoi',
    server: (api) => api.onLogin = () => never,
    steps: _login,
    isAnimated: true,
  );
  _golden(
    'S01-erreur-identifiants',
    server: (api) => api.onLogin = () => throw const AppException(
      code: 'INVALID_CREDENTIALS',
      message: 'Email ou mot de passe incorrect.',
    ),
    steps: _login,
  );
  _golden(
    'S01-compte-suspendu',
    server: (api) => api.onLogin = () => throw const AppException(
      code: 'ACCOUNT_INACTIVE',
      message: 'Ce compte est suspendu. Vous ne pouvez pas vous connecter.',
    ),
    steps: _login,
  );
  _golden(
    'S01-hors-connexion',
    server: (api) => api.onLogin = () => throw networkError,
    steps: _login,
  );
  _golden(
    'S01-session-expiree',
    signedIn: true,
    steps: (tester, container) =>
        container.read(sessionRepositoryProvider.notifier).expire('jwt'),
  );

  _golden(
    'S02-normal',
    steps: (tester, container) async =>
        container.read(appRouterProvider).go(AppRoutes.register),
  );
  _golden(
    'S02-envoi',
    server: (api) => api.onRegister = () => never,
    steps: _register(),
    isAnimated: true,
  );
  _golden(
    'S02-champs-invalides',
    steps: _register({
      'Adresse email': 'salma.bennani@',
      'Téléphone': '0661',
      'Mot de passe': 'court',
    }),
  );
  _golden(
    'S02-email-deja-utilise',
    server: (api) => api.onRegister = () => throw emailTaken,
    steps: _register(),
  );
  _golden(
    'S02-hors-connexion',
    server: (api) => api.onRegister = () => throw networkError,
    steps: _register(),
  );

  _golden('S03-normal', signedIn: true);
  _golden(
    'S03-chargement',
    signedIn: true,
    server: (api) => api.onGetProfile = () => never,
  );
  _golden(
    'S03-erreur',
    signedIn: true,
    server: (api) => api.onGetProfile = () async => throw networkError,
  );
  _golden(
    'S03-deconnexion',
    signedIn: true,
    steps: (tester, _) => _tap(tester, 'Se déconnecter'),
  );
  _golden('S03-modification', signedIn: true, steps: _edit);
  _golden(
    'S03-modification-envoi',
    signedIn: true,
    server: (api) => api.onUpdate = (_) => never,
    steps: _save,
    isAnimated: true,
  );
  _golden(
    'S03-modification-erreur',
    signedIn: true,
    server: (api) => api.onUpdate = (_) => throw emailTaken,
    steps: _save,
  );
}
