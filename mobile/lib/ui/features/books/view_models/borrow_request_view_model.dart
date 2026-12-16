import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/borrowing_repository.dart';
import '../../../core/forms/form_view_model.dart';
import 'book_detail_view_model.dart';

final borrowRequestViewModelProvider = NotifierProvider.autoDispose
    .family<BorrowRequestViewModel, FormStatus, String>(
      BorrowRequestViewModel.new,
    );

/// M02, request of the book [bookId].
class BorrowRequestViewModel extends FormViewModel {
  BorrowRequestViewModel(this.bookId);

  final String bookId;

  Future<bool> send() => submit(
    errors: const {},
    send: () => thenReload(
      () => ref.read(borrowingRepositoryProvider).request(bookId),
      screen: bookDetailViewModelProvider(bookId).future,
    ),
  );
}
