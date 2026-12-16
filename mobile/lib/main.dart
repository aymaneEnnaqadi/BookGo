import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui/core/router/app_router.dart';
import 'ui/core/theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: BookGoApp()));
}

class BookGoApp extends ConsumerWidget {
  const BookGoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'BookGo',
      theme: buildAppTheme(),
      themeMode: ThemeMode.light,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
