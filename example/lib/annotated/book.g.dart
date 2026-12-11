// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'book.dart';

// **************************************************************************
// FirestoreEntityGenerator
// **************************************************************************

extension AuthorFirestoreExtension on Author {
  /// Converts this object to a Firestore-compatible map.
  Map<String, dynamic> toFirestore() => <String, dynamic>{'name': name};
}

Author _$AuthorFromFirestore(Map<String, dynamic> map) =>
    Author(name: map['name'] as String);

extension BookFirestoreExtension on Book {
  /// Converts this object to a Firestore-compatible map.
  Map<String, dynamic> toFirestore() => <String, dynamic>{
    'id': id,
    'title': title,
    'price': price,
    'format': format.name,
    'publishedAt': publishedAt.toIso8601String(),
    'authors': authors.map((e) => e.toFirestore()).toList(),
    'subtitle': subtitle,
  };
}

Book _$BookFromFirestore(Map<String, dynamic> map) => Book(
  id: map['id'] as String,
  title: map['title'] as String,
  price: (map['price'] as num).toDouble(),
  format: BookFormat.values.byName(map['format'] as String),
  publishedAt: firestoreDateTime(map['publishedAt']),
  authors: (map['authors'] as List)
      .map<Author>(
        (e) => Author.fromFirestore(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  subtitle: map['subtitle'] as String?,
);
