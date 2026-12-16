@TestOn('mac-os')
library;

import 'dart:async';

import 'package:bookgo/data/models/user_model.dart';
import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fakes.dart';
import '../../support/golden.dart';
import '../../support/pump_app.dart';

const _fatima = UserModel(
  id: '10000000-0000-4000-8000-000000000002',
  fullName: 'Fatima-Zahra El Idrissi Benjelloun',
  email: 'fatimazahra.elidrissi@example.com',
  phone: '+212661234567',
  roles: ['MEMBER'],
);

void _golden(
  String name, {
  bool signedIn = false,
  void Function(FakeAccountApi api)? server,
  GoldenSteps? steps,
  bool isAnimated = false,
}) => golden(
  name,
  signedIn: signedIn,
  accounts: () {
    final api = FakeAccountApi()..onGetProfile = () async => _fatima;
    server?.call(api);
    return api;
  },
  steps: steps,
  isAnimated: isAnimated,
);

/// S03 is a tab: the application opens on M01.
Future<void> _profile(WidgetTester tester, ProviderContainer container) async {
  container.read(appRouterProvider).go(AppRoutes.profile);
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester, ProviderContainer _) async {
  await fill(tester, {
    'Adresse email': salma.email,
    'Mot de passe': 'motdepasse',
  });
  await tapText(tester, 'Se connecter');
}

GoldenSteps _register([Map<String, String>? values]) =>
    (tester, container) async {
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
      await tapText(tester, 'Créer mon compte');
    };

Future<void> _edit(WidgetTester tester, ProviderContainer container) async {
  container.read(appRouterProvider).go(AppRoutes.editProfile);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester, ProviderContainer container) async {
  await _edit(tester, container);
  await tapText(tester, 'Enregistrer');
}

void main() {
  final never = Completer<Never>().future;

  _golden('S01-normal');
  _golden(
    'S01-champs-vides',
    steps: (tester, _) => tapText(tester, 'Se connecter'),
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
        container.read(sessionRepositoryProvider.notifier).expire(salmaToken),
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

  _golden('S03-normal', signedIn: true, steps: _profile);
  _golden(
    'S03-chargement',
    signedIn: true,
    server: (api) => api.onGetProfile = () => never,
    steps: _profile,
  );
  _golden(
    'S03-erreur',
    signedIn: true,
    server: (api) => api.onGetProfile = () async => throw networkError,
    steps: _profile,
  );
  _golden(
    'S03-deconnexion',
    signedIn: true,
    steps: (tester, container) async {
      await _profile(tester, container);
      await tapText(tester, 'Se déconnecter');
    },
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
