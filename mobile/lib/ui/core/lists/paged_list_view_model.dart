import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../../domain/models/app_exception.dart';
import '../../../domain/models/result_page.dart';

/// The pages loaded so far.
@immutable
class PagedList<T> {
  const PagedList({
    required this.items,
    required this.nextPage,
    this.isLoadingMore = false,
    this.moreError,
  });

  final List<T> items;

  /// Null when everything is loaded.
  final int? nextPage;
  final bool isLoadingMore;

  /// The next page could not be loaded.
  final String? moreError;
}

/// List loaded page by page, and again after any of its [changes].
abstract class PagedListViewModel<T> extends AsyncNotifier<PagedList<T>> {
  @protected
  Future<ResultPage<T>> fetch(int page);

  @protected
  String idOf(T item);

  @protected
  List<ProviderListenable<Object?>> get changes;

  @override
  Future<PagedList<T>> build() async {
    for (final change in changes) {
      ref.listen(change, (_, _) => ref.invalidateSelf());
    }
    return _add(const [], await fetch(0), page: 0);
  }

  /// Loads the first page again. Completes when it is there, or has failed.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Exception {
      // The screen shows the error of the state.
    }
  }

  Future<void> loadMore() async {
    final list = state.value;
    final page = list?.nextPage;
    if (state.isLoading || list == null || page == null || list.isLoadingMore) {
      return;
    }
    final waiting = PagedList(
      items: list.items,
      nextPage: page,
      isLoadingMore: true,
    );
    state = AsyncData(waiting);
    PagedList<T> next;
    try {
      next = _add(list.items, await fetch(page), page: page);
    } on AppException catch (error) {
      next = PagedList(
        items: list.items,
        nextPage: page,
        moreError: error.message,
      );
    }
    // Another search has started since: this answer comes too late.
    if (ref.mounted && identical(state.value, waiting) && !state.isLoading) {
      state = AsyncData(next);
    }
  }

  PagedList<T> _add(List<T> items, ResultPage<T> answer, {required int page}) {
    final ids = {for (final item in items) idOf(item)};
    return PagedList(
      items: [
        ...items,
        // A new item moves the others to the next page in the meantime.
        for (final item in answer.items)
          if (!ids.contains(idOf(item))) item,
      ],
      nextPage: (page + 1) * ResultPage.size < answer.total ? page + 1 : null,
    );
  }
}
