import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Frame of the member space: the open tab, and the tab bar under it.
class MemberTabs extends StatelessWidget {
  const MemberTabs({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _tabs = [
    ('Accueil', Icons.home_outlined, Icons.home_rounded),
    ('Bibliothèque', Icons.menu_book_outlined, Icons.menu_book_rounded),
    ('Activité', Icons.swap_horiz_outlined, Icons.swap_horiz_rounded),
    ('Profil', Icons.person_outlined, Icons.person_rounded),
  ];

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
