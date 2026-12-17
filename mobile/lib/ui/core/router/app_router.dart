import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/session_repository.dart';
import '../../../domain/models/delivery.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/auth/views/register_view.dart';
import '../../features/books/views/book_detail_view.dart';
import '../../features/books/views/book_form_view.dart';
import '../../features/books/views/catalogue_view.dart';
import '../../features/books/views/library_view.dart';
import '../../features/borrowings/views/borrowing_detail_view.dart';
import '../../features/borrowings/views/borrowing_list_view.dart';
import '../../features/driver_application/views/driver_application_view.dart';
import '../../features/incidents/views/report_view.dart';
import '../../features/driver_application/views/driver_form_view.dart';
import '../../features/deliveries/views/delivery_request_view.dart';
import '../../features/deliveries/views/delivery_tracking_view.dart';
import '../../features/missions/views/mission_detail_view.dart';
import '../../features/missions/views/mission_history_view.dart';
import '../../features/missions/views/mission_list_view.dart';
import '../../features/profile/views/edit_profile_view.dart';
import '../../features/profile/views/profile_view.dart';
import '../widgets/space_tabs.dart';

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

  /// M09.
  static const driverApplication = '/profile/driver';
  static const applyAgain = '/profile/driver/apply';

  /// Every page of the driver space is under this address.
  static const _driverSpace = '/driver';

  /// L01, first screen of the driver space.
  static const missions = '$_driverSpace/missions';
  static const missionHistory = '$_driverSpace/history';
  static const driverSpaceProfile = '$_driverSpace/profile';
  static const editDriverSpaceProfile = '$_driverSpace/profile/edit';

  // The detail opens above the tab it comes from, to go back to it.
  static String catalogueBook(String id) => '$home/books/$id';
  static String libraryBook(String id) => '$library/books/$id';
  static String borrowing(String id) => '$activity/borrowings/$id';
  static String borrowedBook(String borrowingId, String bookId) =>
      '${borrowing(borrowingId)}/books/$bookId';

  /// M07.
  static String organizeDelivery(String borrowingId) =>
      '${borrowing(borrowingId)}/organize-delivery';

  /// M07, for the return.
  static String organizeReturn(String borrowingId) =>
      '${borrowing(borrowingId)}/organize-return';

  /// M08.
  static String delivery(String borrowingId, String id) =>
      '${borrowing(borrowingId)}/deliveries/$id';

  /// M10, about the whole borrowing, or about [page]: M08, or L02 and L03.
  static String report(String page) => '$page/report';

  /// L02, then L03.
  static String mission(String id) => '$missions/$id';
  static String pastMission(String id) => '$missionHistory/$id';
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

  GoRoute missionPage() => page(
    ':id',
    (state) => MissionDetailView(id: state.pathParameters['id']!),
    routes: [
      page(
        'report',
        (state) => ReportView(deliveryId: state.pathParameters['id']),
      ),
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
      final session = ref.read(sessionRepositoryProvider);
      final isSignedIn = session.isSignedIn;
      final isPublic = state.matchedLocation.startsWith(AppRoutes.login);
      if (!isSignedIn && !isPublic) return AppRoutes.login;
      if (isSignedIn && isPublic) return AppRoutes.home;
      final path = state.matchedLocation;
      if (path.startsWith('${AppRoutes._driverSpace}/') && !session.isDriver) {
        return AppRoutes.home;
      }
      // Nothing left to ask.
      if (path.startsWith(AppRoutes.driverApplication) && session.isDriver) {
        return AppRoutes.profile;
      }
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
        builder: (context, state, shell) => SpaceTabs.member(shell: shell),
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
              routes: [
                bookPages(),
                page(
                  'organize-delivery',
                  (state) => DeliveryRequestView(
                    borrowingId: state.pathParameters['borrowingId']!,
                  ),
                ),
                page(
                  'organize-return',
                  (state) => DeliveryRequestView(
                    borrowingId: state.pathParameters['borrowingId']!,
                    type: DeliveryType.returning,
                  ),
                ),
                page(
                  'deliveries/:id',
                  (state) => DeliveryTrackingView(
                    borrowingId: state.pathParameters['borrowingId']!,
                    id: state.pathParameters['id']!,
                  ),
                  routes: [
                    page(
                      'report',
                      (state) =>
                          ReportView(deliveryId: state.pathParameters['id']),
                    ),
                  ],
                ),
                page(
                  'report',
                  (state) => ReportView(
                    borrowingId: state.pathParameters['borrowingId'],
                  ),
                ),
              ],
            ),
          ]),
          tab(AppRoutes.profile, const ProfileView(), [
            page(
              'edit',
              (_) => const EditProfileView(profileRoute: AppRoutes.profile),
            ),
            page(
              'driver',
              (_) => const DriverApplicationView(),
              routes: [page('apply', (_) => const DriverFormView())],
            ),
          ]),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => SpaceTabs.driver(shell: shell),
        branches: [
          tab(AppRoutes.missions, const MissionListView(), [missionPage()]),
          tab(AppRoutes.missionHistory, const MissionHistoryView(), [
            missionPage(),
          ]),
          tab(
            AppRoutes.driverSpaceProfile,
            const ProfileView(isInDriverSpace: true),
            [
              page(
                'edit',
                (_) => const EditProfileView(
                  profileRoute: AppRoutes.driverSpaceProfile,
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  ref.onDispose(sessionChanges.dispose);
  return router;
});
