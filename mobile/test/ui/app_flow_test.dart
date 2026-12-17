import 'package:bookgo/data/models/auth_model.dart';
import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_books.dart';
import '../support/fakes.dart';
import '../support/pump_app.dart';

void main() {
  late FakeAccountApi api;
  late FakeTokenStorage storage;

  setUp(() {
    api = FakeAccountApi();
    storage = FakeTokenStorage();
  });

  FakeTokenStorage signedIn() =>
      FakeTokenStorage(token: 'jwt', email: salma.email);

  testWidgets('registers, logs in and opens the catalogue', (tester) async {
    await pumpApp(tester, api: api, storage: storage);
    await tester.tap(find.text('Créer un compte'));
    await tester.pumpAndSettle();

    await fill(tester, {
      'Nom complet': 'Salma Bennani',
      'Adresse email': salma.email,
      'Téléphone': '0661234567',
      'Mot de passe': 'motdepasse',
    });
    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();

    expect(find.text('Trouver un livre'), findsOneWidget);
    expect(storage.token, 'jwt');

    await openTab(tester, 'Profil');
    expect(find.text('Salma Bennani'), findsOneWidget);
  });

  testWidgets('logs in from the keyboard', (tester) async {
    await pumpApp(tester, api: api, storage: storage);
    await fill(tester, {
      'Adresse email': salma.email,
      'Mot de passe': 'motdepasse',
    });
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Trouver un livre'), findsOneWidget);
  });

  testWidgets('goes to the login when only the registration succeeded', (
    tester,
  ) async {
    api.onLogin = () => throw networkError;
    final container = await pumpApp(tester, api: api, storage: storage);
    container.read(appRouterProvider).go(AppRoutes.register);
    await tester.pumpAndSettle();
    await fill(tester, {
      'Nom complet': 'Salma Bennani',
      'Adresse email': salma.email,
      'Téléphone': '0661234567',
      'Mot de passe': 'motdepasse',
    });
    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();

    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Créer mon compte'), findsNothing);
  });

  testWidgets('an email already used leads to the login', (tester) async {
    api.onRegister = () => throw emailTaken;
    final container = await pumpApp(tester, api: api, storage: storage);
    container.read(appRouterProvider).go(AppRoutes.register);
    await tester.pumpAndSettle();
    await fill(tester, {
      'Nom complet': 'Salma Bennani',
      'Adresse email': salma.email,
      'Téléphone': '0661234567',
      'Mot de passe': 'motdepasse',
    });
    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();
    expect(find.text(emailTaken.message), findsOneWidget);
    // What was typed is kept.
    expect(find.text(salma.email), findsOneWidget);

    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('BookGo'), findsOneWidget);
  });

  testWidgets('the password can be shown', (tester) async {
    await pumpApp(tester, api: api, storage: storage);
    bool isHidden() => tester
        .widget<TextField>(
          find.descendant(
            of: field('Mot de passe'),
            matching: find.byType(TextField),
          ),
        )
        .obscureText;

    expect(isHidden(), isTrue);
    await tester.tap(find.byTooltip('Afficher le mot de passe'));
    await tester.pump();
    expect(isHidden(), isFalse);
    expect(find.byTooltip('Masquer le mot de passe'), findsOneWidget);
  });

  testWidgets('protected pages need a session', (tester) async {
    final container = await pumpApp(tester, api: api, storage: storage);
    for (final route in [
      AppRoutes.home,
      AppRoutes.catalogueBook('1'),
      AppRoutes.addBook,
      AppRoutes.activity,
      AppRoutes.borrowing('1'),
      AppRoutes.editProfile,
      AppRoutes.driverApplication,
      AppRoutes.missions,
      '/autre',
    ]) {
      container.read(appRouterProvider).go(route);
      await tester.pumpAndSettle();
      expect(find.text('Se connecter'), findsOneWidget, reason: route);
    }
    expect(api.calls, isEmpty);
  });

  testWidgets('a logged in user does not see the login', (tester) async {
    final container = await pumpApp(tester, api: api, storage: signedIn());
    await tester.pumpAndSettle();
    expect(find.text('Trouver un livre'), findsOneWidget);

    container.read(appRouterProvider).go(AppRoutes.login);
    await tester.pumpAndSettle();
    expect(find.text('Trouver un livre'), findsOneWidget);
  });

  testWidgets('an expired token leads to the login, with the email', (
    tester,
  ) async {
    final container = await pumpApp(tester, api: api, storage: signedIn());
    await tester.pumpAndSettle();

    await container.read(sessionRepositoryProvider.notifier).expire('jwt');
    await tester.pumpAndSettle();

    expect(find.textContaining('Votre session a expiré.'), findsOneWidget);
    expect(find.text(salma.email), findsOneWidget);

    await fill(tester, {'Mot de passe': 'motdepasse'});
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text('Trouver un livre'), findsOneWidget);
  });

  testWidgets('logs out after a confirmation', (tester) async {
    final storage = signedIn();
    await pumpApp(tester, api: api, storage: storage);
    await tester.pumpAndSettle();
    await openTab(tester, 'Profil');

    await tester.tap(find.text('Se déconnecter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(storage.token, 'jwt');

    await tester.tap(find.text('Se déconnecter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Se déconnecter').last);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('BookGo'), findsOneWidget);
    expect(find.text(salma.email), findsNothing);
    expect(storage.token, isNull);
  });

  testWidgets('the next user does not see the previous profile', (
    tester,
  ) async {
    final container = await pumpApp(tester, api: api, storage: signedIn());
    await tester.pumpAndSettle();
    await openTab(tester, 'Profil');
    await container.read(sessionRepositoryProvider.notifier).end();
    await tester.pumpAndSettle();

    api.onLogin = () async => const AuthModel(accessToken: 'b', user: salma);
    await fill(tester, {'Adresse email': 'a@b.ma', 'Mot de passe': 'x'});
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    await openTab(tester, 'Profil');
    expect(api.calls.where((c) => c == 'getProfile'), hasLength(2));
  });

  testWidgets('edits the profile', (tester) async {
    await pumpApp(tester, api: api, storage: signedIn());
    await tester.pumpAndSettle();
    await openTab(tester, 'Profil');
    await tester.tap(find.text('Modifier le profil'));
    await tester.pumpAndSettle();

    await fill(tester, {'Nom complet': 'Salma B.'});
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Salma B.'), findsOneWidget);
    expect(find.text('Enregistrer'), findsNothing);
    expect(
      api.calls.last,
      'updateProfile Salma B., ${salma.email}, '
      '${salma.phone}',
    );
  });

  testWidgets('the profile can be loaded again', (tester) async {
    api.onGetProfile = () async => throw networkError;
    await pumpApp(tester, api: api, storage: signedIn());
    await tester.pumpAndSettle();
    await openTab(tester, 'Profil');
    expect(find.text('Connexion impossible'), findsOneWidget);
    expect(find.text('Se déconnecter'), findsOneWidget);

    api.onGetProfile = () async => salma;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Salma Bennani'), findsOneWidget);
  });

  testWidgets('screens follow the accessibility guidelines', (tester) async {
    final semantics = tester.ensureSemantics();
    final container = await pumpApp(
      tester,
      api: api,
      storage: storage,
      books: FakeBookApi([
        bookModel(),
        bookModel(id: 'mine', ownerId: salma.id),
      ]),
    );
    Future<void> check() async {
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    await check();
    expect(find.bySemanticsLabel('Adresse email'), findsOneWidget);
    container.read(appRouterProvider).go(AppRoutes.register);
    await check();
    await container
        .read(sessionRepositoryProvider.notifier)
        .start(token: salmaToken, email: salma.email);
    for (final route in [
      AppRoutes.home,
      AppRoutes.catalogueBook(bookModel().id),
      AppRoutes.library,
      AppRoutes.libraryBook('mine'),
      AppRoutes.editLibraryBook('mine'),
      AppRoutes.addBook,
      AppRoutes.activity,
      AppRoutes.profile,
      AppRoutes.editProfile,
    ]) {
      container.read(appRouterProvider).go(route);
      await check();
    }
    semantics.dispose();
  });
}
