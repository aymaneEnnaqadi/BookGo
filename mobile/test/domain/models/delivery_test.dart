import 'package:bookgo/domain/models/delivery.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fake_deliveries.dart';
import '../../support/fakes.dart';

void main() {
  test('each member has one code, only while it is useful', () {
    for (final (status, sender, recipient) in [
      ('PENDING', null, null),
      ('ASSIGNED', CodeOperation.pickup, CodeOperation.delivery),
      ('PICKED_UP', null, CodeOperation.delivery),
      ('IN_TRANSIT', null, CodeOperation.delivery),
      ('DELIVERED', null, null),
      ('COMPLETED', null, null),
      ('FAILED', null, null),
      ('CANCELLED', null, null),
    ]) {
      final delivery = deliveryAt(status).toDomain();
      expect(delivery.codeFor(youssefId), sender, reason: status);
      expect(delivery.codeFor(salma.id), recipient, reason: status);
      expect(delivery.codeFor('someone else'), isNull);
    }
  });
}
