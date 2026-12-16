import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/book_repository.dart';
import '../../../../domain/models/book.dart';
import '../../../../domain/models/result_page.dart';
import '../../../core/lists/paged_list_view_model.dart';
import 'book_list_view_model.dart';

@immutable
class CatalogueFilters {
  const CatalogueFilters({this.query = '', this.category});

  final String query;

  /// Null for all the categories.
  final BookCategory? category;

  bool get isEmpty => query.isEmpty && category == null;

  @override
  bool operator ==(Object other) =>
      other is CatalogueFilters &&
      other.query == query &&
      other.category == category;

  @override
  int get hashCode => Object.hash(query, category);
}

final catalogueFiltersProvider =
    NotifierProvider.autoDispose<CatalogueFiltersViewModel, CatalogueFilters>(
      CatalogueFiltersViewModel.new,
    );

/// M01, what the user looks for.
class CatalogueFiltersViewModel extends Notifier<CatalogueFilters> {
  static const typingPause = Duration(milliseconds: 300);

  Timer? _typing;

  @override
  CatalogueFilters build() {
    ref.onDispose(() => _typing?.cancel());
    return const CatalogueFilters();
  }

  /// Searches when the user stops typing, not at each letter.
  void type(String query) {
    _typing?.cancel();
    _typing = Timer(typingPause, () => search(query));
  }

  void search(String query) {
    _typing?.cancel();
    state = CatalogueFilters(query: query.trim(), category: state.category);
  }

  void choose(BookCategory? category) =>
      state = CatalogueFilters(query: state.query, category: category);

  void clear() {
    _typing?.cancel();
    state = const CatalogueFilters();
  }
}

final catalogueViewModelProvider =
    AsyncNotifierProvider.autoDispose<CatalogueViewModel, PagedList<Book>>(
      CatalogueViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// M01, the books found. New filters start a new search, and the answer to the
/// previous one is ignored.
class CatalogueViewModel extends BookListViewModel {
  late CatalogueFilters _filters;

  @override
  Future<PagedList<Book>> build() {
    _filters = ref.watch(catalogueFiltersProvider);
    return super.build();
  }

  @override
  Future<ResultPage<Book>> fetch(int page) => ref
      .read(bookRepositoryProvider)
      .searchCatalogue(
        query: _filters.query,
        category: _filters.category,
        page: page,
      );
}
