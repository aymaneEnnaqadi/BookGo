import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/data/services/account_api.dart';
import 'package:bookgo/data/services/book_api.dart';
import 'package:bookgo/data/services/borrowing_api.dart';
import 'package:bookgo/data/services/delivery_api.dart';
import 'package:bookgo/data/services/driver_api.dart';
import 'package:bookgo/data/services/incident_api.dart';
import 'package:bookgo/data/services/photo_picker.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_books.dart';
import 'fake_borrowings.dart';
import 'fake_deliveries.dart';
import 'fake_drivers.dart';
import 'fake_incidents.dart';
import 'fakes.dart';

/// Starts the whole application like `main`, with a fake server and storage.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  FakeAccountApi? api,
  FakeBookApi? books,
  FakeBorrowingApi? borrowings,
  FakeDriverApi? drivers,
  FakeDeliveryApi? deliveries,
  FakeIncidentApi? incidents,
  FakePhotoPicker? photos,
  FakeTokenStorage? storage,
  Size size = const Size(360, 780),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  borrowings ??= deliveries?.borrowings;
  final bookApi = books ?? borrowings?.books ?? FakeBookApi();
  final container = ProviderContainer(
    overrides: [
      accountApiProvider.overrideWithValue(api ?? FakeAccountApi()),
      bookApiProvider.overrideWithValue(bookApi),
      borrowingApiProvider.overrideWithValue(
        borrowings ?? FakeBorrowingApi(bookApi),
      ),
      driverApiProvider.overrideWithValue(
        drivers ?? deliveries?.drivers ?? FakeDriverApi(),
      ),
      deliveryApiProvider.overrideWithValue(deliveries ?? FakeDeliveryApi()),
      incidentApiProvider.overrideWithValue(incidents ?? FakeIncidentApi()),
      photoPickerProvider.overrideWithValue(photos ?? FakePhotoPicker()),
      tokenStorageProvider.overrideWithValue(storage ?? FakeTokenStorage()),
    ],
  );
  addTearDown(container.dispose);
  await container.read(sessionRepositoryProvider.notifier).restore();
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const BookGoApp()),
  );
  await tester.pump();
  return container;
}

/// The text field under [label].
Finder field(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label && w.child is TextField,
);

Future<void> fill(WidgetTester tester, Map<String, String> values) async {
  for (final MapEntry(:key, :value) in values.entries) {
    await tester.enterText(field(key), value);
  }
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}
