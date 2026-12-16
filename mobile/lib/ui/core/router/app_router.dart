import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/session_repository.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/auth/views/register_view.dart';
import '../../features/profile/views/edit_profile_view.dart';
import '../../features/profile/views/profile_view.dart';

abstract final class AppRoutes {
  static const login = '/login';
  static const register = '/login/register';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';

  /// First screen after the login. It becomes M01 with milestone 3.
  static const home = profile;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final sessionChanges = ValueNotifier(0);
  ref.listen(sessionRepositoryProvider, (_, _) => sessionChanges.value++);

  final router = GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: sessionChanges,
    redirect: (context, state) {
      final isSignedIn = ref.read(sessionRepositoryProvider).isSignedIn;
      final isPublic = state.matchedLocation.startsWith(AppRoutes.login);
      if (!isSignedIn && !isPublic) return AppRoutes.login;
      if (isSignedIn && isPublic) return AppRoutes.home;
      return null;
    },
    // An unknown address, typed in a browser.
    onException: (context, state, router) => router.go(AppRoutes.home),
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginView(),
        routes: [
          GoRoute(
            path: 'register',
            builder: (context, state) => const RegisterView(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileView(),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (context, state) => const EditProfileView(),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  ref.onDispose(sessionChanges.dispose);
  return router;
});
