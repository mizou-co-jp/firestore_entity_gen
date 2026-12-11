import 'package:firestore_entity_gen/firestore_entity_gen.dart';

part 'book.g.dart';

/// Format of a [Book].
enum BookFormat { paperback, hardcover, ebook }

/// An author embedded in a [Book] document.
@FirestoreEntity()
class Author {
  /// Author name.
  final String name;

  /// Creates an [Author].
  const Author({required this.name});

  /// Creates an [Author] from a Firestore map.
  factory Author.fromFirestore(Map<String, dynamic> map) =>
      _$AuthorFromFirestore(map);
}

/// A document in the `books` collection.
@FirestoreEntity(collection: 'books')
class Book {
  /// Document ID.
  final String id;

  /// Title.
  final String title;

  /// Price; Firestore may return an int for whole numbers.
  final double price;

  /// Format.
  final BookFormat format;

  /// Publication date (accepts `Timestamp`, ISO string or `DateTime`).
  final DateTime publishedAt;

  /// Authors.
  final List<Author> authors;

  /// Optional subtitle.
  final String? subtitle;

  /// Creates a [Book].
  const Book({
    required this.id,
    required this.title,
    required this.price,
    required this.format,
    required this.publishedAt,
    required this.authors,
    this.subtitle,
  });

  /// Creates a [Book] from a Firestore map.
  factory Book.fromFirestore(Map<String, dynamic> map) =>
      _$BookFromFirestore(map);
}
