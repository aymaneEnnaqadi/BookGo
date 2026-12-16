import '../../domain/models/book.dart';
import '../../domain/models/result_page.dart';

/// `BookDto` of `docs/API-CONTRACTS.md`.
class BookModel {
  const BookModel({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.title,
    required this.author,
    required this.category,
    required this.description,
    required this.condition,
    required this.coverUrl,
    required this.status,
  });

  factory BookModel.fromJson(Map<String, dynamic> json) => BookModel(
    id: json['id'] as String,
    ownerId: json['ownerId'] as String,
    ownerName: json['ownerName'] as String,
    title: json['title'] as String,
    author: json['author'] as String,
    category: json['category'] as String,
    description: json['description'] as String,
    condition: json['condition'] as String,
    coverUrl: json['coverUrl'] as String?,
    status: json['status'] as String,
  );

  final String id;
  final String ownerId;
  final String ownerName;
  final String title;
  final String author;
  final String category;
  final String description;
  final String condition;
  final String? coverUrl;
  final String status;

  Book toDomain() => Book(
    id: id,
    ownerId: ownerId,
    ownerName: ownerName,
    title: title,
    author: author,
    category: BookCategory.values.firstWhere(
      (value) => value.code == category,
      orElse: () => BookCategory.other,
    ),
    description: description,
    condition: BookCondition.values.firstWhere(
      (value) => value.code == condition,
    ),
    coverUrl: coverUrl,
    status: BookStatus.values.firstWhere((value) => value.code == status),
  );
}

/// Page of `BookDto`.
class BookPageModel {
  const BookPageModel({required this.content, required this.totalElements});

  factory BookPageModel.fromJson(Map<String, dynamic> json) => BookPageModel(
    content: [
      for (final book in json['content'] as List)
        BookModel.fromJson(book as Map<String, dynamic>),
    ],
    totalElements: json['totalElements'] as int,
  );

  final List<BookModel> content;
  final int totalElements;

  ResultPage<Book> toDomain() => ResultPage(
    items: [for (final book in content) book.toDomain()],
    total: totalElements,
  );
}
