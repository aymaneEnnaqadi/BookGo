import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/book_model.dart';
import 'api_client.dart';

final bookApiProvider = Provider<BookApi>(
  (ref) => BookApi(ref.watch(dioProvider)),
);

/// Book routes of Book Service.
class BookApi {
  const BookApi(this._dio);

  final Dio _dio;

  Future<BookPageModel> search({
    String query = '',
    String? category,
    bool isMine = false,
    required int page,
    required int size,
  }) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/books',
      queryParameters: {
        if (query.isNotEmpty) 'q': query,
        'category': ?category,
        if (isMine) 'owner': 'me',
        'page': page,
        'size': size,
      },
    );
    return BookPageModel.fromJson(response.data!);
  });

  Future<BookModel> getBook(String id) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>('/books/$id');
    return BookModel.fromJson(response.data!);
  });

  /// Creates a book, or changes the book [id].
  Future<BookModel> save({
    String? id,
    required String title,
    required String author,
    required String category,
    required String description,
    required String condition,
  }) => guardApiCall(() async {
    final response = await _dio.request<Map<String, dynamic>>(
      id == null ? '/books' : '/books/$id',
      options: Options(method: id == null ? 'POST' : 'PUT'),
      data: {
        'title': title,
        'author': author,
        'category': category,
        'description': description,
        'condition': condition,
      },
    );
    return BookModel.fromJson(response.data!);
  });

  Future<void> withdraw(String id) =>
      guardApiCall(() => _dio.delete<void>('/books/$id'));

  Future<BookModel> sendCover(String id, Uint8List photo) =>
      guardApiCall(() async {
        final response = await _dio.put<Map<String, dynamic>>(
          '/books/$id/cover',
          // The server looks at the content, so the name does not matter.
          data: FormData.fromMap({
            'file': MultipartFile.fromBytes(photo, filename: 'cover'),
          }),
        );
        return BookModel.fromJson(response.data!);
      });

  /// [url] is `Book.coverUrl`.
  Future<Uint8List> getCover(String url) => guardApiCall(() async {
    final response = await _dio.get<Uint8List>(
      url,
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data!;
  });
}
