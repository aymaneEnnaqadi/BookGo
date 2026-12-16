import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/repositories/session_repository.dart';
import 'ui/core/router/app_router.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/core/theme/app_tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  // Before the first screen, so that a logged in user never sees the login.
  await container.read(sessionRepositoryProvider.notifier).restore();
  runApp(
    UncontrolledProviderScope(container: container, child: const BookGoApp()),
  );
}

class BookGoApp extends ConsumerWidget {
  const BookGoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'BookGo',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      themeMode: ThemeMode.light,
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(appRouterProvider),
      // Phone layouts stay readable in a wide browser window.
      builder: (context, child) => ColoredBox(
        color: AppColors.bgApp,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSize.maxContent),
            child: child,
          ),
        ),
      ),
    );
  }
}
