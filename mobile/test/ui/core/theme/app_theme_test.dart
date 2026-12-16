import 'package:bookgo/ui/core/theme/app_theme.dart';
import 'package:bookgo/ui/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every text style of the theme uses Figtree', () {
    final t = buildAppTheme().textTheme;
    final styles = [
      t.displayLarge, t.displayMedium, t.displaySmall, //
      t.headlineLarge, t.headlineMedium, t.headlineSmall,
      t.titleLarge, t.titleMedium, t.titleSmall,
      t.bodyLarge, t.bodyMedium, t.bodySmall,
      t.labelLarge, t.labelMedium, t.labelSmall,
    ];
    for (final style in styles) {
      expect(style?.fontFamily, 'Figtree');
    }
  });

  testWidgets('Material adds no letter spacing to the token styles', (
    tester,
  ) async {
    late TextTheme t;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) {
            t = Theme.of(context).textTheme;
            return const SizedBox();
          },
        ),
      ),
    );
    for (final style in [
      t.headlineMedium,
      t.titleLarge,
      t.bodyLarge,
      t.bodyMedium,
      t.labelLarge,
    ]) {
      expect(style?.letterSpacing, 0);
    }
  });

  testWidgets('the bundled font applies the token weights', (tester) async {
    final loader = FontLoader(AppTextStyles.fontFamily)
      ..addFont(rootBundle.load('assets/fonts/Figtree.ttf'));
    await tester.runAsync(loader.load);

    double width(FontWeight weight) {
      final painter = TextPainter(
        text: TextSpan(
          text: 'Bibliothèque partagée',
          style: AppTextStyles.body.copyWith(fontWeight: weight),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      addTearDown(painter.dispose);
      return painter.width;
    }

    // A variable font that ignored the weight would give equal widths.
    expect(width(FontWeight.w500), greaterThan(width(FontWeight.w400)));
    expect(width(FontWeight.w600), greaterThan(width(FontWeight.w500)));
  });
}
