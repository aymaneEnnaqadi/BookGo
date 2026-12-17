import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_books.dart';
import 'fake_borrowings.dart';
import 'fake_deliveries.dart';
import 'fake_drivers.dart';
import 'fake_incidents.dart';
import 'fakes.dart';
import 'pump_app.dart';

// Pictures of the real screens, to compare with docs/design/screens/. They are
// drawn on macOS: another system draws the text slightly differently.
// After a wanted change: flutter test --update-goldens test/ui/goldens

const _formats = {
  '360': (Size(360, 780), 1.0),
  '412': (Size(412, 915), 1.0),
  '360-texte-200': (Size(360, 780), 2.0),
};

/// Photo of a book of the mockups.
Uint8List coverPhoto(String name) =>
    File('test/support/covers/$name.png').readAsBytesSync();

typedef GoldenSteps = Future<void> Function(
  WidgetTester tester,
  ProviderContainer container,
);

void golden(
  String name, {
  bool signedIn = false,

  /// Opens the driver space too.
  bool isDriver = false,
  FakeAccountApi Function()? accounts,
  FakeBookApi Function()? books,
  FakeBorrowingApi Function()? borrowings,
  FakeDriverApi Function()? drivers,
  FakeDeliveryApi Function()? deliveries,
  FakeIncidentApi Function()? incidents,
  FakePhotoPicker Function()? photos,
  GoldenSteps? steps,
  bool isAnimated = false,
}) {
  for (final MapEntry(key: format, value: (size, scale)) in _formats.entries) {
    testWidgets('$name at $format', (tester) async {
      final container = await pumpApp(
        tester,
        api: accounts?.call(),
        books: books?.call(),
        borrowings: borrowings?.call(),
        drivers: drivers?.call(),
        deliveries: deliveries?.call(),
        incidents: incidents?.call(),
        photos: photos?.call(),
        storage: FakeTokenStorage(
          token: isDriver
              ? salmaDriverToken
              : signedIn
              ? salmaToken
              : null,
          email: signedIn || isDriver ? salma.email : null,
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
      await _loadPhotos(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('images/$name-$format.png'),
      );
    });
  }
}

/// Photos are decoded outside the fake time of the tests.
Future<void> _loadPhotos(WidgetTester tester) async {
  final images = find.byType(Image, skipOffstage: false).evaluate().toList();
  if (images.isEmpty) return;
  await tester.runAsync(() async {
    for (final element in images) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pump();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pump();
}
