@TestOn('mac-os')
library;

import 'dart:async';

import 'package:bookgo/data/models/delivery_model.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fake_borrowings.dart';
import '../../support/fake_deliveries.dart';
import '../../support/fakes.dart';
import '../../support/golden.dart';
import '../../support/pump_app.dart';

const _address = {'Votre adresse': '14, avenue Al Massira, Agdal, Rabat'};
const _borrowing = 'b';

/// Return of the book that [salma] borrowed from Youssef, or when [toSalma],
/// of her book that Karim borrowed.
DeliveryModel _returnAt(String status, {bool toSalma = false}) {
  final step = const [
    'PENDING',
    'ASSIGNED',
    'PICKED_UP',
    'IN_TRANSIT',
    'DELIVERED',
    'COMPLETED',
  ].indexOf(status);
  final delivery = returnModel(
    id: 'delivery',
    status: status,
    driverName: step >= 1 ? 'Nadia Tazi' : null,
    assignedAt: step >= 1 ? '2026-12-17T10:40:00' : null,
    pickedUpAt: step >= 2 ? '2026-12-17T14:05:00' : null,
    deliveredAt: step >= 4 ? '2026-12-17T16:20:00' : null,
    completedAt: step >= 5 ? '2026-12-17T16:22:00' : null,
  );
  if (!toSalma) return delivery;
  return deliveryModel(
    id: 'delivery',
    type: 'RETURN',
    senderId: karimId,
    senderName: 'Karim Alaoui',
    recipientId: salma.id,
    recipientName: salma.fullName,
    payerId: karimId,
    driverName: delivery.driverName,
    pickupAddress: '14, avenue Al Massira, Agdal, Rabat',
    destinationAddress: '12, rue Ibn Batouta, Fès',
    status: status,
    assignedAt: delivery.assignedAt,
    pickedUpAt: delivery.pickedUpAt,
    deliveredAt: delivery.deliveredAt,
    completedAt: delivery.completedAt,
  );
}

void _golden(
  String name, {
  required String route,
  List<DeliveryModel> deliveries = const [],
  void Function(FakeDeliveryApi api)? server,
  GoldenSteps? steps,
  bool isAnimated = false,
}) => golden(
  name,
  signedIn: true,
  deliveries: () {
    final borrowings = FakeBorrowingApi(FakeBookApi(const []), [
      borrowingModel(
        id: _borrowing,
        bookStatus: 'RESERVED',
        status: 'ACCEPTED',
        acceptedAt: '2026-12-15T12:00:00Z',
      ),
    ]);
    final api = FakeDeliveryApi(borrowings: borrowings, deliveries: deliveries);
    server?.call(api);
    return api;
  },
  steps: (tester, container) async {
    container.read(appRouterProvider).go(route);
    await tester.pumpAndSettle();
    await steps?.call(tester, container);
  },
  isAnimated: isAnimated,
);

/// Writes the address, adds [supplement] dirhams, then taps [button].
GoldenSteps _fill({int supplement = 5, String? button}) => (tester, _) async {
  await fill(tester, _address);
  FocusManager.instance.primaryFocus?.unfocus();
  for (var i = 0; i < supplement; i++) {
    await tester.ensureVisible(find.byTooltip('Ajouter 1 MAD'));
    await tester.tap(find.byTooltip('Ajouter 1 MAD'));
    await tester.pump();
  }
  if (button != null) await tapText(tester, button);
};

void main() {
  final never = Completer<Never>().future;
  Future<void> fail() async => throw networkError;
  const confirm = 'Confirmer pour 15,00 MAD';

  final m07 = AppRoutes.organizeDelivery(_borrowing);
  _golden('M07-normal', route: m07);
  _golden('M07-rempli', route: m07, steps: _fill());
  _golden(
    'M07-adresse-manquante',
    route: m07,
    steps: (tester, _) => tapText(tester, 'Confirmer pour 10,00 MAD'),
  );
  _golden(
    'M07-envoi',
    route: m07,
    server: (api) => api.beforeCreate = () => never,
    steps: _fill(button: confirm),
    isAnimated: true,
  );
  _golden(
    'M07-erreur-envoi',
    route: m07,
    server: (api) => api.beforeCreate = fail,
    steps: _fill(button: confirm),
  );
  _golden(
    'M07-prix-minimum-change',
    route: m07,
    server: (api) => api.beforeCreate = () async => api.minimumPrice = '16.00',
    steps: _fill(button: confirm),
  );
  _golden(
    'M07-deja-organisee',
    route: m07,
    server: (api) => api.beforeCreate = () async => throw alreadyOrganized,
    steps: _fill(button: confirm),
  );
  _golden(
    'M07-chargement',
    route: m07,
    server: (api) => api.beforePrice = () => never,
  );
  _golden('M07-erreur', route: m07, server: (api) => api.beforePrice = fail);
  _golden(
    'M07-retour',
    route: AppRoutes.organizeReturn(_borrowing),
    server: (api) => api.borrowings!.answer(_borrowing, 'BORROWED'),
    steps: _fill(supplement: 0),
  );

  final m08 = AppRoutes.delivery(_borrowing, 'delivery');
  for (final MapEntry(key: name, value: delivery) in {
    'emprunteur-en-attente': deliveryAt('PENDING'),
    'proprietaire-en-attente': sentDeliveryAt('PENDING'),
    'proprietaire-livreur-affecte': sentDeliveryAt('ASSIGNED'),
    'emprunteur-livreur-affecte': deliveryAt('ASSIGNED'),
    'proprietaire-transport': sentDeliveryAt('IN_TRANSIT'),
    'emprunteur-transport': deliveryAt('IN_TRANSIT'),
    'emprunteur-livre-recu': deliveryAt('DELIVERED'),
    'terminee': deliveryAt('COMPLETED'),
    'echec': deliveryAt('FAILED'),
    'annulee': deliveryAt('CANCELLED'),
    'retour-emprunteur-en-attente': _returnAt('PENDING'),
    'retour-emprunteur-livreur-affecte': _returnAt('ASSIGNED'),
    'retour-emprunteur-transport': _returnAt('IN_TRANSIT'),
    'retour-proprietaire-transport': _returnAt('IN_TRANSIT', toSalma: true),
    'retour-proprietaire-termine': _returnAt('COMPLETED', toSalma: true),
  }.entries) {
    _golden('M08-$name', route: m08, deliveries: [delivery]);
  }
  _golden(
    'M08-annulation',
    route: m08,
    deliveries: [deliveryAt('PENDING')],
    steps: (tester, _) => tapText(tester, 'Annuler la livraison'),
  );
  _golden(
    'M08-retour-annulation',
    route: m08,
    deliveries: [_returnAt('PENDING')],
    steps: (tester, _) => tapText(tester, 'Annuler le retour'),
  );
  _golden(
    'M08-code-indisponible',
    route: m08,
    deliveries: [deliveryAt('ASSIGNED')],
    server: (api) => api.beforeCode = fail,
  );
  _golden(
    'M08-code-bloque',
    route: m08,
    deliveries: [deliveryAt('IN_TRANSIT')],
    server: (api) => api.beforeCode = () async => throw blockedCode,
  );
  _golden(
    'M08-chargement',
    route: m08,
    server: (api) => api.beforeGet = () => never,
  );
  _golden('M08-erreur', route: m08, server: (api) => api.beforeGet = fail);
  _golden('M08-introuvable', route: m08);
  _golden(
    'M08-a-confirmer',
    route: m08,
    server: (api) => api.borrowings!.link(_borrowing, 'delivery'),
  );
}
