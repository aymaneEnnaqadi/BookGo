import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/book_repository.dart';
import '../../../../data/repositories/borrowing_repository.dart';
import '../../../../data/repositories/session_repository.dart';
import '../../../../domain/models/borrowing.dart';
import '../../../../domain/models/result_page.dart';
import '../../../core/lists/paged_list_view_model.dart';

/// The three lists of M05.
enum BorrowingFilter {
  sent('Envoyées', BorrowingScope.outgoing, BorrowingStatus.active),
  received('Reçues', BorrowingScope.incoming, BorrowingStatus.active),
  history('Historique', BorrowingScope.all, BorrowingStatus.ended);

  const BorrowingFilter(this.label, this.scope, this.statuses);

  final String label;
  final BorrowingScope scope;
  final Set<BorrowingStatus> statuses;
}

final borrowingFilterProvider =
    NotifierProvider.autoDispose<BorrowingFilterViewModel, BorrowingFilter>(
      BorrowingFilterViewModel.new,
    );

class BorrowingFilterViewModel extends Notifier<BorrowingFilter> {
  @override
  BorrowingFilter build() => BorrowingFilter.sent;

  void choose(BorrowingFilter filter) => state = filter;
}

final borrowingListViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      BorrowingListViewModel,
      PagedList<Borrowing>
    >(
      BorrowingListViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// M05.
class BorrowingListViewModel extends PagedListViewModel<Borrowing> {
  late BorrowingFilter _filter;

  @override
  String idOf(Borrowing item) => item.id;

  /// A withdrawn book refuses its requests, and a book can change its title.
  @override
  get changes => [borrowingChangesProvider, bookChangesProvider];

  @override
  Future<PagedList<Borrowing>> build() async {
    _filter = ref.watch(borrowingFilterProvider);
    // The list is paused while the user is on another screen. Other members
    // may have answered in the meantime.
    var isLoaded = false;
    ref.onResume(
      () => scheduleMicrotask(() {
        // Opening the screen for the first time also resumes the list.
        if (isLoaded && ref.mounted) ref.invalidateSelf();
      }),
    );
    try {
      return await super.build();
    } finally {
      isLoaded = true;
    }
  }

  @override
  Future<ResultPage<Borrowing>> fetch(int page) => ref
      .read(borrowingRepositoryProvider)
      .getBorrowings(
        scope: _filter.scope,
        statuses: _filter.statuses,
        page: page,
      );

  bool isOwner(Borrowing borrowing) =>
      borrowing.ownerId == ref.read(sessionRepositoryProvider).userId;
}
