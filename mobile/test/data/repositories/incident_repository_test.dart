import 'package:bookgo/data/repositories/incident_repository.dart';
import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/data/services/api_client.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/domain/models/incident.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fake_server.dart';
import '../../support/fakes.dart';

const _incident = {
  'id': '50000000-0000-4000-8000-000000000001',
  'borrowingId': '30000000-0000-4000-8000-000000000001',
  'deliveryId': null,
  'reporterId': '10000000-0000-4000-8000-000000000001',
  'category': 'BOOK_DAMAGED',
  'description': 'La couverture est déchirée.',
  'status': 'RESOLVED',
  'resolution': 'Le propriétaire a été contacté.',
  'createdAt': '2026-12-17T12:00:00.123456Z',
  'resolvedAt': '2026-12-17T15:00:00Z',
};

void main() {
  late FakeServer server;
  late ProviderContainer container;

  IncidentRepository incidents() => container.read(incidentRepositoryProvider);
  int changes() => container.read(incidentChangesProvider);

  setUp(() async {
    server = FakeServer(_incident);
    container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(
          FakeTokenStorage(token: salmaToken),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(dioProvider).httpClientAdapter = server;
    await container.read(sessionRepositoryProvider.notifier).restore();
  });

  Future<Incident> report() => incidents().report(
    borrowingId: 'b',
    deliveryId: 'd',
    category: IncidentCategory.delay,
    description: '  Le livreur est en retard. ',
  );

  test('reports with the fields of the contract', () async {
    server.status = 201;
    final incident = await report();

    expect(server.request.method, 'POST');
    expect(server.request.path, '/incidents');
    expect(server.request.data, {
      'borrowingId': 'b',
      'deliveryId': 'd',
      'category': 'DELAY',
      'description': 'Le livreur est en retard.',
    });
    expect(incident.category, IncidentCategory.bookDamaged);
    expect(incident.status, IncidentStatus.resolved);
    expect(incident.resolution, 'Le propriétaire a été contacté.');
    expect(incident.createdAt.isUtc, isFalse);
    expect(changes(), 1);
  });

  test('a report without answer may exist', () async {
    server
      ..status = 503
      ..answer = {'code': 'SERVICE_UNAVAILABLE', 'message': 'Refus.'};
    await expectLater(report(), throwsA(isA<AppException>()));
    expect(changes(), 1);
  });

  test('lists the reports of a borrowing', () async {
    server.answer = {
      'content': [_incident],
      'page': 0,
      'size': 100,
      'totalElements': 1,
      'totalPages': 1,
    };
    final reports = await incidents().getReports('b');

    expect(server.request.uri.path, endsWith('/incidents'));
    expect(server.request.uri.queryParameters, {
      'borrowingId': 'b',
      'page': '0',
      'size': '100',
    });
    expect(reports.single.description, 'La couverture est déchirée.');
    expect(changes(), 0);
  });
}
