# firestore_entity_gen

[![pub package](https://img.shields.io/pub/v/firestore_entity_gen.svg)](https://pub.dev/packages/firestore_entity_gen)
[![CI](https://github.com/mizou-co-jp/firestore_entity_gen/actions/workflows/ci.yml/badge.svg)](https://github.com/mizou-co-jp/firestore_entity_gen/actions/workflows/ci.yml)

Generate typed Dart classes for your Firestore documents, with a
`fromFirestore` factory and a `toFirestore()` method, either by sampling a real
collection (one CLI command) or from classes you annotate (`build_runner`).
No `cloud_firestore` dependency, so it works with any Firestore client.

## Before / After

You write this (annotation workflow):

```dart
@FirestoreEntity(collection: 'books')
class Book {
  final String id;
  final String title;
  final double price;
  final BookFormat format; // enum
  final DateTime publishedAt;
  final List<Author> authors; // nested @FirestoreEntity class
  final String? subtitle;

  const Book({required this.id, required this.title, required this.price,
      required this.format, required this.publishedAt,
      required this.authors, this.subtitle});

  factory Book.fromFirestore(Map<String, dynamic> map) =>
      _$BookFromFirestore(map);
}
```

`dart run build_runner build` writes this (real output from
[`example/`](example), trimmed to `Book`):

```dart
extension BookFirestoreExtension on Book {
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
```

Use it:

```dart
final book = Book.fromFirestore({...snapshot.data()!, 'id': snapshot.id});
await ref.set(book.toFirestore());
```

Don't want to write the class at all? The CLI samples a live collection and
generates the class too (see [Workflow 1](#workflow-1-generate-classes-from-a-collection-cli)).

## Quick start

```sh
dart pub add firestore_entity_gen
dart pub add dev:build_runner     # only for the annotation workflow
```

**From an existing collection** (no class to write):

```sh
gcloud auth application-default login
dart run firestore_entity_gen:gen_from_firestore -p <PROJECT_ID> -c users -o lib/models
# -> lib/models/users.dart + lib/models/users.firestore.dart
```

**From your own class:** annotate it with `@FirestoreEntity()`, add
`part 'x.g.dart';`, then run `dart run build_runner build`.

Either way you get `X.fromFirestore(...)` and `x.toFirestore()`.

## Why

- **Less hand-written mapping.** No `fromJson`/`toJson` to keep in sync with
  the fields; nested entities, lists, maps and enums are converted for you.
- **Firestore-shaped by default.** `DateTime` is read from a `Timestamp`, ISO
  string or epoch ms, `double` accepts the `int` Firestore may return, and
  the document ID is a first-class `id` field. Plain `json_serializable`
  needs custom converters for these.
- **Start from the data.** The CLI infers field types (nullability, enums,
  renamed keys) from real documents, so you do not need to write the class
  first. `json_serializable` has no equivalent.

## Two ways to generate

| | **CLI** (`gen_from_firestore`) | **Annotation** (`@FirestoreEntity` + `build_runner`) |
|---|---|---|
| You write | nothing | the class |
| Types come from | sampling real documents in a collection | your field declarations |
| Output | `<collection>.dart` + `<collection>.firestore.dart` | `<file>.g.dart` |

The CLI-generated class takes the ID as `User.fromFirestore(snapshot.data()!, id: snapshot.id)`;
annotated classes read `id` from the map (see [The `id` field](#the-id-field)).

## Workflow 1: generate classes from a collection (CLI)

The CLI reads documents through the Firestore REST API using a token from the
[Google Cloud CLI](https://cloud.google.com/sdk/docs/install):

```sh
gcloud auth application-default login
# optional: gcloud auth application-default set-quota-project <PROJECT_ID>

dart run firestore_entity_gen:gen_from_firestore \
  -p <PROJECT_ID> -c users -o lib/models
```

This writes `lib/models/users.dart` and `lib/models/users.firestore.dart`:

```dart
// lib/models/users.dart
import 'package:firestore_entity_gen/firestore_entity_gen.dart';

part 'users.firestore.dart';

/// Entity for documents in the `users` collection.
class User {
  final int age;
  final DateTime createdAt;
  final String displayName;
  final String id;

  /// Firestore field `last-login`.
  final DateTime? lastLogin;
  final UserPlan plan; // with --enum
  final double score;
  final List<String> tags;

  const User({required this.age, /* ... */ this.lastLogin, /* ... */});

  factory User.fromFirestore(Map<String, dynamic> map, {String? id}) =>
      _$UserFromFirestore(map, id);
}
```

How types are inferred:

- Each field's type is merged across the sampled documents (`int` + `double`
  becomes `double`; anything else that disagrees becomes `dynamic`).
- A field that is missing or `null` in any document becomes nullable.
- `timestampValue` becomes `DateTime`; maps become `Map<String, dynamic>`.
- `id` (the document ID) is always added.
- Keys that are not valid Dart identifiers, and snake_case keys, are renamed
  to lowerCamelCase (`last-login` → `lastLogin`, `created_at` → `createdAt`)
  while the original key is used in the map. If two keys end up with the same
  name, the key that was already a valid name keeps it and the other gets a
  number (`createdAt`, `createdAt2`).

Options (`--help` shows all):

| Option | Default | Description |
|---|---|---|
| `-p, --project` | | GCP project id (required for REST) |
| `-c, --collection` | | Collection id or subcollection path such as `users/u1/posts`; files and class are named after the last segment (required) |
| `-d, --database` | `(default)` | Firestore database id |
| `-o, --out` | `lib/generated` | Output directory |
| `--class-name` | singular of collection | Name of the generated class |
| `--max-docs` | `1000` | Max documents to sample |
| `--enum` | off | Turn `String` fields with a few repeating values into enums |
| `--enum-threshold` | `20` | Max distinct values for `--enum` |
| `-j, --json-file` | | Read an array of Firestore REST documents from a file instead of calling the API |
| `--service-account` | | Service account JSON passed to gcloud |

The generated files are meant to be regenerated, not edited.

## Workflow 2: annotate your own classes (`build_runner`)

```dart
import 'package:firestore_entity_gen/firestore_entity_gen.dart';

part 'book.g.dart';

enum BookFormat { paperback, hardcover, ebook }

@FirestoreEntity()
class Author {
  final String name;
  const Author({required this.name});
  factory Author.fromFirestore(Map<String, dynamic> map) =>
      _$AuthorFromFirestore(map);
}

@FirestoreEntity(collection: 'books')
class Book {
  final String id;
  final String title;
  final double price;
  final BookFormat format;
  final DateTime publishedAt;
  final List<Author> authors;
  final String? subtitle;

  const Book({
    required this.id,
    required this.title,
    required this.price,
    required this.format,
    required this.publishedAt,
    required this.authors,
    this.subtitle,
  });

  factory Book.fromFirestore(Map<String, dynamic> map) =>
      _$BookFromFirestore(map);
}
```

```sh
dart run build_runner build
```

Rules for annotated classes:

- The unnamed constructor must use **named parameters only**; each parameter
  needs a public field/getter with the same name.
- Parameters with a default value (`this.count = 0`) use it when the key is
  missing from the map (for non-nullable parameters, also when it is `null`).
- Add `factory X.fromFirestore(Map<String, dynamic> map) => _$XFromFirestore(map);`.
  Nested entities (like `Author`) are read through their `fromFirestore` and
  written through their generated `toFirestore()`.

## Supported types

| Dart type | Written as | Read from |
|---|---|---|
| `String`, `int`, `bool`, `num` | as is | same type |
| `double` | as is | any `num` (Firestore may return an `int`) |
| `DateTime` | ISO-8601 string | `Timestamp`, ISO string, `DateTime` or epoch ms |
| enums | `.name` | name string |
| `Map<String, dynamic>` | as is | any `Map` |
| `List<T>` | elements converted | elements converted |
| `Map<String, T>` | values converted | values converted |
| nested `@FirestoreEntity` class | `toFirestore()` | `fromFirestore()` |

All of them may be nullable.

`DateTime` is written as a string so that the package does not depend on
`cloud_firestore`. If you need a Firestore `Timestamp`, convert the value
before writing it.

## The `id` field

Firestore keeps the document ID outside the document data.

**CLI-generated classes** take it as a named argument (falling back to
`map['id']` when it is omitted):

```dart
final user = User.fromFirestore(snap.data()!, id: snap.id);
```

If the documents also contain a field that is itself called `id`, the
document ID still becomes `id` and that field is generated as `idField`
(read from and written to the `id` key). `toFirestore()` then writes
`idField` under `id` and leaves the document ID out. Otherwise
`toFirestore()` includes `id`; remove it before writing if you do not want it
stored in the document.

**Annotated classes** read every field from the map, so add the ID to it:

```dart
final book = Book.fromFirestore({...snap.data()!, 'id': snap.id});
```

## Example

See [`example/`](example) for a runnable package that uses both workflows and
round-trip tests.

## License

MIT. See [LICENSE](LICENSE).

---

[<img src="https://raw.githubusercontent.com/mizou-co-jp/firestore_entity_gen/refs/heads/main/image/snapshot-bmc-button.png" alt="Buy me a coffee" width="160">](https://buymeacoffee.com/sogablog)
