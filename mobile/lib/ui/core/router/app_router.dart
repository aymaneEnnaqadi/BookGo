import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/session_repository.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/auth/views/register_view.dart';
import '../../features/books/views/book_detail_view.dart';
import '../../features/books/views/book_form_view.dart';
import '../../features/books/views/catalogue_view.dart';
import '../../features/books/views/library_view.dart';
import '../../features/borrowings/views/borrowing_detail_view.dart';
import '../../features/borrowings/views/borrowing_list_view.dart';
import '../../features/profile/views/edit_profile_view.dart';
import '../../features/profile/views/profile_view.dart';
import '../widgets/member_tabs.dart';

abstract final class AppRoutes {
  static const login = '/login';
  static const register = '/login/register';

  /// M01, first screen after the login.
  static const home = '/home';
  static const library = '/library';
  static const addBook = '/library/add';
  static const activity = '/activity';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';

  // The detail opens above the tab it comes from, to go back to it.
  static String catalogueBook(String id) => '$home/books/$id';
  static String libraryBook(String id) => '$library/books/$id';
  static String borrowing(String id) => '$activity/borrowings/$id';
  static String borrowedBook(String borrowingId, String bookId) =>
      '${borrowing(borrowingId)}/books/$bookId';
  static String editLibraryBook(String id) => '${libraryBook(id)}/edit';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final sessionChanges = ValueNotifier(0);
  ref.listen(sessionRepositoryProvider, (_, _) => sessionChanges.value++);

  // Pages that open above the tab bar.
  final rootKey = GlobalKey<NavigatorState>();

  GoRoute page(
    String path,
    Widget Function(GoRouterState state) builder, {
    List<RouteBase> routes = const [],
  }) => GoRoute(
    path: path,
    parentNavigatorKey: rootKey,
    builder: (context, state) => builder(state),
    routes: routes,
  );

  GoRoute bookPages() => page(
    'books/:id',
    (state) => BookDetailView(
      id: state.pathParameters['id']!,
      editRoute: '${state.matchedLocation}/edit',
    ),
    routes: [
      page('edit', (state) => EditBookView(id: state.pathParameters['id']!)),
    ],
  );

  StatefulShellBranch tab(
    String path,
    Widget view, [
    List<RouteBase> routes = const [],
  ]) => StatefulShellBranch(
    routes: [
      GoRoute(path: path, builder: (context, state) => view, routes: routes),
    ],
  );

  final router = GoRouter(
    navigatorKey: rootKey,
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
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MemberTabs(shell: shell),
        branches: [
          tab(AppRoutes.home, const CatalogueView(), [bookPages()]),
          tab(AppRoutes.library, const LibraryView(), [
            page('add', (_) => const AddBookView()),
            bookPages(),
          ]),
          tab(AppRoutes.activity, const BorrowingListView(), [
            page(
              'borrowings/:borrowingId',
              (state) =>
                  BorrowingDetailView(id: state.pathParameters['borrowingId']!),
              routes: [bookPages()],
            ),
          ]),
          tab(AppRoutes.profile, const ProfileView(), [
            page('edit', (_) => const EditProfileView()),
          ]),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  ref.onDispose(sessionChanges.dispose);
  return router;
});
