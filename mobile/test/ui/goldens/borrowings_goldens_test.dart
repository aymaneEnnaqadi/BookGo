@TestOn('mac-os')
library;

import 'dart:async';

import 'package:bookgo/data/models/borrowing_model.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fake_borrowings.dart';
import '../../support/fakes.dart';
import '../../support/golden.dart';
import '../../support/pump_app.dart';

const _verne = 'Vingt mille lieues sous les mers, édition intégrale illustrée';
const _accepted = '2026-12-15T12:00:00Z';

// The borrowings of the mockups. The tests have no Arabic font, so the Arabic
// title is drawn as boxes. The application shows it correctly.
BorrowingModel _boite({String status = 'PENDING'}) =>
    borrowingModel(id: 'boite', bookCoverUrl: 'boite', status: status);

BorrowingModel _bread({
  String status = 'ACCEPTED',
  String? outboundDeliveryId,
}) => borrowingModel(
  outboundDeliveryId: outboundDeliveryId,
  id: 'bread',
  bookTitle: 'الخبز الحافي',
  bookAuthor: 'محمد شكري',
  ownerName: 'Nadia El Fassi',
  bookStatus: 'RESERVED',
  status: status,
  acceptedAt: _accepted,
);

BorrowingModel _habits({
  String borrowerName = 'Karim Alaoui',
  String bookStatus = 'AVAILABLE',
  String status = 'PENDING',
  String? acceptedAt,
  String? borrowedAt,
  String? returnedAt,
  String? outboundDeliveryId,
  String? returnDeliveryId,
}) => receivedModel(
  id: 'habits',
  bookCoverUrl: 'habits',
  bookStatus: bookStatus,
  borrowerName: borrowerName,
  status: status,
  acceptedAt: acceptedAt,
  borrowedAt: borrowedAt,
  returnedAt: returnedAt,
  outboundDeliveryId: outboundDeliveryId,
  returnDeliveryId: returnDeliveryId,
);

/// Atomic Habits, that [salma] borrowed from Youssef.
BorrowingModel _borrowedHabits({
  String status = 'BORROWED',
  String bookStatus = 'BORROWED',
  String? returnedAt,
  String? returnDeliveryId,
}) => borrowingModel(
  id: 'habits',
  bookTitle: 'Atomic Habits',
  bookAuthor: 'James Clear',
  bookCoverUrl: 'habits',
  bookStatus: bookStatus,
  status: status,
  acceptedAt: _accepted,
  borrowedAt: '2026-12-18T12:00:00Z',
  returnedAt: returnedAt,
  outboundDeliveryId: 'd',
  returnDeliveryId: returnDeliveryId,
);

void _golden(
  String name, {
  List<BorrowingModel> borrowings = const [],
  void Function(FakeBorrowingApi api)? server,
  String? route,
  GoldenSteps? steps,
  bool isAnimated = false,
}) => golden(
  name,
  signedIn: true,
  borrowings: () {
    final books = FakeBookApi(const [])
      ..onGetCover = (url) async => coverPhoto(url);
    final api = FakeBorrowingApi(books, borrowings);
    server?.call(api);
    return api;
  },
  steps: (tester, container) async {
    container
        .read(appRouterProvider)
        .go(
          route ??
              (borrowings.length == 1
                  ? AppRoutes.borrowing(borrowings.single.id)
                  : AppRoutes.activity),
        );
    await tester.pumpAndSettle();
    await steps?.call(tester, container);
  },
  isAnimated: isAnimated,
);

GoldenSteps _tap(List<String> texts) => (tester, _) async {
  for (final text in texts) {
    await tester.pumpAndSettle();
    await tapText(tester, text);
  }
};

Future<void> _writeAddress(
  WidgetTester tester,
  ProviderContainer container,
) async {
  await _tap(['Accepter'])(tester, container);
  await tester.pumpAndSettle();
  await fill(tester, {
    'Adresse de collecte': '12, rue Ibn Batouta, appartement 4, Fès',
  });
  FocusManager.instance.primaryFocus?.unfocus();
}

void main() {
  final never = Completer<Never>().future;
  Future<void> fail() async => throw networkError;

  _golden(
    'M05-envoyees',
    borrowings: [
      _boite(),
      _bread(),
      borrowingModel(
        id: 'passe',
        bookTitle: 'Le Passé simple',
        bookCoverUrl: 'passe',
        ownerName: 'Omar Tazi',
        status: 'BORROWED',
      ),
    ],
  );
  _golden(
    'M05-recues',
    borrowings: [
      _habits(),
      receivedModel(
        id: 'verne',
        bookTitle: _verne,
        borrowerName: 'Nadia El Fassi',
      ),
      receivedModel(
        id: 'passe',
        bookTitle: 'Le Passé simple',
        bookCoverUrl: 'passe',
        borrowerName: 'Omar Tazi',
        status: 'ACCEPTED',
      ),
    ],
    steps: _tap(['Reçues']),
  );
  _golden(
    'M05-historique',
    borrowings: [
      _habits(borrowerName: 'Nadia El Fassi', status: 'COMPLETED'),
      _bread(status: 'CANCELLED'),
      _boite(status: 'REJECTED'),
    ],
    steps: _tap(['Historique']),
  );
  _golden('M05-chargement', server: (api) => api.beforeSearch = () => never);
  _golden('M05-vide-envoyees');
  _golden('M05-vide-recues', steps: _tap(['Reçues']));
  _golden('M05-vide-historique', steps: _tap(['Historique']));
  _golden('M05-erreur', server: (api) => api.beforeSearch = fail);

  _golden('M06-proprietaire-en-attente', borrowings: [_habits()]);
  _golden(
    'M06-proprietaire-adresse',
    borrowings: [_habits()],
    steps: _writeAddress,
  );
  _golden(
    'M06-proprietaire-adresse-manquante',
    borrowings: [_habits()],
    steps: _tap(['Accepter', 'Accepter la demande']),
  );
  _golden(
    'M06-proprietaire-adresse-envoi',
    borrowings: [_habits()],
    server: (api) => api.beforeChange = () => never,
    steps: (tester, container) async {
      await _writeAddress(tester, container);
      await tapText(tester, 'Accepter la demande');
    },
    isAnimated: true,
  );
  _golden(
    'M06-proprietaire-refus',
    borrowings: [_habits()],
    steps: _tap(['Refuser']),
  );
  _golden(
    'M06-proprietaire-refus-erreur',
    borrowings: [_habits()],
    server: (api) => api.beforeChange = fail,
    steps: _tap(['Refuser', 'Refuser la demande']),
  );
  _golden(
    'M06-proprietaire-livre-reserve',
    borrowings: [
      _habits(borrowerName: 'Nadia El Fassi', bookStatus: 'RESERVED'),
    ],
  );
  _golden(
    'M06-proprietaire-acceptee',
    borrowings: [
      _habits(
        bookStatus: 'RESERVED',
        status: 'ACCEPTED',
        acceptedAt: _accepted,
      ),
    ],
  );
  _golden(
    'M06-proprietaire-livraison',
    borrowings: [
      _habits(
        bookStatus: 'RESERVED',
        status: 'ACCEPTED',
        acceptedAt: _accepted,
        outboundDeliveryId: 'd',
      ),
    ],
  );
  _golden(
    'M06-emprunteur-livraison',
    borrowings: [_bread(outboundDeliveryId: 'd')],
  );
  _golden('M06-emprunteur-en-attente', borrowings: [_boite()]);
  _golden(
    'M06-emprunteur-annulation',
    borrowings: [_boite()],
    steps: _tap(['Annuler la demande']),
  );
  _golden(
    'M06-emprunteur-livre-reserve',
    borrowings: [
      borrowingModel(
        id: 'verne',
        bookTitle: _verne,
        bookAuthor: 'Jules Verne',
        bookStatus: 'RESERVED',
      ),
    ],
  );
  _golden('M06-emprunteur-acceptee', borrowings: [_bread()]);
  _golden(
    'M06-emprunteur-annulation-emprunt',
    borrowings: [_bread()],
    steps: _tap(["Annuler l'emprunt"]),
  );
  _golden('M06-refusee', borrowings: [_boite(status: 'REJECTED')]);
  _golden('M06-annulee', borrowings: [_habits(status: 'CANCELLED')]);
  _golden(
    'M06-proprietaire-livre-emprunte',
    borrowings: [
      _habits(
        bookStatus: 'BORROWED',
        status: 'BORROWED',
        acceptedAt: _accepted,
        borrowedAt: '2026-12-18T12:00:00Z',
        outboundDeliveryId: 'd',
      ),
    ],
  );
  _golden('M06-emprunteur-livre-emprunte', borrowings: [_borrowedHabits()]);
  _golden(
    'M06-emprunteur-retour',
    borrowings: [_borrowedHabits(status: 'RETURNING', returnDeliveryId: 'r')],
  );
  _golden(
    'M06-proprietaire-retour',
    borrowings: [
      _habits(
        bookStatus: 'BORROWED',
        status: 'RETURNING',
        acceptedAt: _accepted,
        borrowedAt: '2026-12-18T12:00:00Z',
        outboundDeliveryId: 'd',
        returnDeliveryId: 'r',
      ),
    ],
  );
  _golden(
    'M06-emprunteur-restitue',
    borrowings: [
      _borrowedHabits(
        status: 'COMPLETED',
        bookStatus: 'AVAILABLE',
        returnedAt: '2027-01-20T12:00:00Z',
        returnDeliveryId: 'r',
      ),
    ],
  );
  _golden(
    'M06-restitue',
    borrowings: [
      _habits(
        status: 'COMPLETED',
        acceptedAt: _accepted,
        borrowedAt: '2026-12-18T12:00:00Z',
        returnedAt: '2027-01-20T12:00:00Z',
        outboundDeliveryId: 'd',
        returnDeliveryId: 'r',
      ),
    ],
  );
  final route = AppRoutes.borrowing('x');
  _golden(
    'M06-chargement',
    route: route,
    server: (api) => api.beforeGet = () => never,
  );
  _golden('M06-erreur', route: route, server: (api) => api.beforeGet = fail);
  _golden('M06-introuvable', route: route);
}
