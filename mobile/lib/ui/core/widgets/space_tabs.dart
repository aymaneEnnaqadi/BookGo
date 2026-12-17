import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

typedef _Tab = (String label, IconData icon, IconData selectedIcon);

/// Frame of a space: the open tab, and the tab bar under it.
class SpaceTabs extends StatelessWidget {
  const SpaceTabs.member({super.key, required this.shell}) : _tabs = _member;

  const SpaceTabs.driver({super.key, required this.shell}) : _tabs = _driver;

  final StatefulNavigationShell shell;
  final List<_Tab> _tabs;

  static const _member = [
    ('Accueil', Icons.home_outlined, Icons.home_rounded),
    ('Bibliothèque', Icons.menu_book_outlined, Icons.menu_book_rounded),
    ('Activité', Icons.swap_horiz_outlined, Icons.swap_horiz_rounded),
    _profile,
  ];

  static const _driver = [
    ('Missions', Icons.local_shipping_outlined, Icons.local_shipping_rounded),
    ('Historique', Icons.history_outlined, Icons.history_rounded),
    _profile,
  ];

  static const _profile = (
    'Profil',
    Icons.person_outlined,
    Icons.person_rounded,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      // Four labels cannot double in size on a 360 px screen.
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.1,
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: shell.goBranch,
          destinations: [
            for (final (label, icon, selectedIcon) in _tabs)
              NavigationDestination(
                icon: Icon(icon),
                selectedIcon: Icon(selectedIcon),
                label: label,
                tooltip: '',
              ),
          ],
        ),
      ),
    );
  }
}
