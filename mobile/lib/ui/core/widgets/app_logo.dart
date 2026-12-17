import 'package:flutter/material.dart';

/// The BookGo logo: the open book with its road, then the name.
///
/// It is drawn in the color of the texts, on a light background. Its sources
/// are in `docs/design/logo/`.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  /// Close to the line of a `headline`, which the logo replaces.
  static const _height = 40.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      header: true,
      image: true,
      label: 'BookGo',
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Image.asset(
          'assets/images/logo.png',
          // It grows with the text size chosen by the user.
          height: MediaQuery.textScalerOf(context).scale(_height),
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
