/// Codes of `docs/API-CONTRACTS.md`, texts of `docs/DESIGN.md` section 7.
enum BookCategory {
  novel('NOVEL', 'Roman'),
  poetryTheatre('POETRY_THEATRE', 'Poésie et théâtre'),
  youth('YOUTH', 'Jeunesse'),
  comics('COMICS', 'Bande dessinée'),
  history('HISTORY', 'Histoire'),
  religion('RELIGION', 'Religion et spiritualité'),
  selfHelp('SELF_HELP', 'Développement personnel'),
  science('SCIENCE', 'Sciences et techniques'),
  education('EDUCATION', 'Scolaire et universitaire'),
  other('OTHER', 'Autre');

  const BookCategory(this.code, this.label);

  final String code;
  final String label;
}

/// State of the paper book, not of its loan.
enum BookCondition {
  asNew('NEW', 'Neuf'),
  good('GOOD', 'Bon état'),
  used('USED', 'Usagé'),
  worn('WORN', 'Abîmé');

  const BookCondition(this.code, this.label);

  final String code;
  final String label;
}

enum BookStatus {
  available('AVAILABLE', 'Disponible'),
  reserved('RESERVED', 'Réservé'),
  borrowed('BORROWED', 'Emprunté'),

  /// Withdrawn by its owner, for good.
  unavailable('UNAVAILABLE', 'Retiré du catalogue');

  const BookStatus(this.code, this.label);

  final String code;
  final String label;
}

class Book {
  const Book({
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

  final String id;
  final String ownerId;
  final String ownerName;
  final String title;
  final String author;
  final BookCategory category;
  final String description;
  final BookCondition condition;

  /// Address of the photo for the API client. It changes with the photo.
  final String? coverUrl;
  final BookStatus status;

  bool get canBeEdited => status != BookStatus.unavailable;

  bool get canBeWithdrawn => status == BookStatus.available;
}

/// What the owner fills in. The category and the condition have no default.
class BookDraft {
  const BookDraft({
    required this.title,
    required this.author,
    required this.category,
    required this.condition,
    required this.description,
  });

  final String title;
  final String author;
  final BookCategory? category;
  final BookCondition? condition;
  final String description;
}

class BookPage {
  const BookPage({required this.books, required this.total});

  final List<Book> books;

  /// Number of books in all the pages.
  final int total;
}
