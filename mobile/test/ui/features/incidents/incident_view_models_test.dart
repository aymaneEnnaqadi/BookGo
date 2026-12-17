import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/data/services/borrowing_api.dart';
import 'package:bookgo/data/services/delivery_api.dart';
import 'package:bookgo/data/services/incident_api.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/incident.dart';
import 'package:bookgo/ui/features/incidents/view_models/report_view_model.dart';
import 'package:bookgo/ui/features/incidents/view_models/send_report_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_books.dart';
import '../../../support/fake_borrowings.dart';
import '../../../support/fake_deliveries.dart';
import '../../../support/fake_incidents.dart';
import '../../../support/fakes.dart';

void main() {
  const borrowingId = '30000000-0000-4000-8000-000000000001';
  late FakeIncidentApi api;
  late FakeDeliveryApi deliveries;
  late ProviderContainer container;

  setUp(() async {
    final borrowings = FakeBorrowingApi(FakeBookApi(const []), [
      borrowingModel(status: 'BORROWED', bookStatus: 'BORROWED'),
    ]);
    deliveries = FakeDeliveryApi(
      borrowings: borrowings,
      deliveries: [returnModel(status: 'ASSIGNED', driverName: 'Nadia Tazi')],
    );
    api = FakeIncidentApi([
      incidentModel(id: 'other', borrowingId: 'another borrowing'),
      incidentModel(status: 'RESOLVED', resolution: 'Le livreur a été averti.'),
    ]);
    container = ProviderContainer(
      overrides: [
        borrowingApiProvider.overrideWithValue(borrowings),
        deliveryApiProvider.overrideWithValue(deliveries),
        incidentApiProvider.overrideWithValue(api),
        tokenStorageProvider.overrideWithValue(
          FakeTokenStorage(token: salmaToken),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sessionRepositoryProvider.notifier).restore();
  });

  Future<ReportPage> load(ReportTarget target) {
    container.listen(reportViewModelProvider(target), (_, _) {});
    return container.read(reportViewModelProvider(target).future);
  }

  test('names the borrowing and lists its reports only', () async {
    final page = await load((borrowingId: borrowingId, deliveryId: null));
    expect(page.subject, 'Emprunt de La Boîte à merveilles');
    expect(page.reports.single.status, IncidentStatus.resolved);
    expect(api.calls, ['search $borrowingId']);
  });

  test('names the return, and finds its borrowing', () async {
    final page = await load((borrowingId: null, deliveryId: 'return'));
    expect(page.subject, 'Retour de La Boîte à merveilles');
    expect(page.borrowingId, borrowingId);
  });

  test('a driver who sees only the summary cannot report', () async {
    deliveries.available = [missionModel(id: 'mission')];
    await expectLater(
      load((borrowingId: null, deliveryId: 'mission')),
      throwsException,
    );
  });

  group('send', () {
    const target = (borrowingId: null, deliveryId: 'return');
    final sending = sendReportViewModelProvider(target);

    Future<bool> send(IncidentCategory? chosen, String text) async {
      await load(target);
      container.listen(sending, (_, _) {});
      return container
          .read(sending.notifier)
          .send(borrowingId: borrowingId, chosen: chosen, text: text);
    }

    test('checks both fields before sending', () async {
      expect(await send(null, '   '), isFalse);
      expect(container.read(sending).fieldErrors, {
        SendReportViewModel.category: 'Choisissez un motif.',
        SendReportViewModel.description: 'La description est obligatoire.',
      });
      expect(await send(IncidentCategory.other, 'x' * 1001), isFalse);
      expect(container.read(sending).fieldErrors.keys, [
        SendReportViewModel.description,
      ]);
      expect(api.calls.where((call) => call.startsWith('report')), isEmpty);
    });

    test('the list shows the new report when the form is free', () async {
      expect(await send(IncidentCategory.payment, 'Pas de monnaie.'), isTrue);
      expect(api.calls, contains('report return PAYMENT Pas de monnaie.'));
      final page = container.read(reportViewModelProvider(target)).requireValue;
      expect(page.reports.first.category, IncidentCategory.payment);
      expect(page.reports, hasLength(2));
    });

    test('shows the refusal of the server', () async {
      api.beforeReport = () async => throw invalidDeliveryState;
      expect(await send(IncidentCategory.delay, 'Toujours rien.'), isFalse);
      expect(container.read(sending).message, invalidDeliveryState.message);
    });
  });
}
