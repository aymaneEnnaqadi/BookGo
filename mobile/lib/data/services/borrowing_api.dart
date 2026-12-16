import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/borrowing_model.dart';
import 'api_client.dart';

final borrowingApiProvider = Provider<BorrowingApi>(
  (ref) => BorrowingApi(ref.watch(dioProvider)),
);

/// Borrowing routes of Book Service.
class BorrowingApi {
  const BorrowingApi(this._dio);

  final Dio _dio;

  Future<BorrowingPageModel> search({
    required String scope,
    required List<String> statuses,
    String? bookId,
    required int page,
    required int size,
  }) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/borrowings',
      queryParameters: {
        'scope': scope,
        // Sent as status=PENDING&status=ACCEPTED.
        'status': statuses,
        'bookId': ?bookId,
        'page': page,
        'size': size,
      },
    );
    return BorrowingPageModel.fromJson(response.data!);
  });

  Future<BorrowingModel> getBorrowing(String id) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>('/borrowings/$id');
    return BorrowingModel.fromJson(response.data!);
  });

  Future<void> request(String bookId) => guardApiCall(
    () => _dio.post<void>('/borrowings', data: {'bookId': bookId}),
  );

  Future<void> accept(String id, {required String ownerPickupAddress}) =>
      guardApiCall(
        () => _dio.patch<void>(
          '/borrowings/$id/accept',
          data: {'ownerPickupAddress': ownerPickupAddress},
        ),
      );

  Future<void> reject(String id) =>
      guardApiCall(() => _dio.patch<void>('/borrowings/$id/reject'));

  Future<void> cancel(String id) =>
      guardApiCall(() => _dio.patch<void>('/borrowings/$id/cancel'));
}
