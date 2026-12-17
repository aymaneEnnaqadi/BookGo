@TestOn('mac-os')
library;

import 'dart:async';

import 'package:bookgo/data/models/incident_model.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fake_borrowings.dart';
import '../../support/fake_deliveries.dart';
import '../../support/fake_incidents.dart';
import '../../support/fakes.dart';
import '../../support/golden.dart';
import '../../support/pump_app.dart';

const _borrowing = '30000000-0000-4000-8000-000000000001';
const _text =
    'La couverture est arrivée déchirée sur toute la hauteur. Elle était '
    "intacte quand j'ai prêté le livre.";

/// The reports of the mockup, the newest first.
final _sent = [
  incidentModel(
    id: 'damaged',
    category: 'BOOK_DAMAGED',
    description: _text,
    createdAt: '2027-01-20T17:05:00Z',
  ),
  incidentModel(
    id: 'late',
    description:
        'Le livreur est arrivé avec trois heures de retard, sans prévenir.',
    status: 'RESOLVED',
    resolution: 'Nous avons rappelé au livreur de prévenir en cas de retard.',
    createdAt: '2026-12-18T08:40:00Z',
  ),
];

/// M10 for the return that [salma] organized, or else for her borrowing.
void _golden(
  String name, {
  bool aboutBorrowing = false,
  List<IncidentModel> incidents = const [],
  void Function(FakeIncidentApi api)? server,
  GoldenSteps? steps,
  bool isAnimated = false,
}) => golden(
  name,
  signedIn: true,
  deliveries: () => FakeDeliveryApi(
    borrowings: FakeBorrowingApi(FakeBookApi(const []), [
      borrowingModel(status: 'RETURNING', bookStatus: 'BORROWED'),
    ]),
    deliveries: [returnModel(status: 'ASSIGNED', driverName: 'Nadia Tazi')],
  ),
  incidents: () {
    final api = FakeIncidentApi([...incidents]);
    server?.call(api);
    return api;
  },
  steps: (tester, container) async {
    container
        .read(appRouterProvider)
        .go(
          AppRoutes.report(
            aboutBorrowing
                ? AppRoutes.borrowing(_borrowing)
                : AppRoutes.delivery(_borrowing, 'return'),
          ),
        );
    await tester.pumpAndSettle();
    await steps?.call(tester, container);
  },
  isAnimated: isAnimated,
);

GoldenSteps _fill({String? button}) => (tester, _) async {
  await tapText(tester, 'Choisissez un motif');
  await tester.pumpAndSettle();
  await tapText(tester, 'Livre abîmé');
  await tester.pumpAndSettle();
  await fill(tester, {'Description': _text});
  FocusManager.instance.primaryFocus?.unfocus();
  if (button != null) await tapText(tester, button);
};

void main() {
  final never = Completer<Never>().future;
  Future<void> fail() async => throw networkError;
  const send = 'Envoyer le signalement';

  _golden('M10-normal');
  _golden(
    'M10-motif',
    steps: (tester, _) => tapText(tester, 'Choisissez un motif'),
  );
  _golden('M10-rempli', steps: _fill());
  _golden('M10-champs-manquants', steps: (tester, _) => tapText(tester, send));
  _golden(
    'M10-envoi',
    steps: _fill(button: send),
    server: (api) => api.beforeReport = () => never,
    isAnimated: true,
  );
  _golden(
    'M10-erreur-envoi',
    steps: _fill(button: send),
    server: (api) => api.beforeReport = fail,
  );
  _golden(
    'M10-envoye',
    incidents: [_sent.last],
    steps: _fill(button: send),
  );
  _golden('M10-avec-signalements', aboutBorrowing: true, incidents: _sent);
  _golden('M10-chargement', server: (api) => api.beforeSearch = () => never);
  _golden('M10-erreur', server: (api) => api.beforeSearch = fail);
}
