# Changelog

## 0.1.1

- README: add an overview, a quick start and a platform support table.

## 0.1.0

First stable release.

### Breaking changes
- Requires Dart 3.9 or later and the current analyzer / build / source_gen
  (analyzer 9–14, build 4–5, source_gen 4.1+).
- CLI: the generated part file is now `<collection>.firestore.dart` instead of
  `<collection>.g.dart`. The old name collided with `build_runner`, which
  deleted the file. Delete the old `.g.dart` file and re-run the CLI.
- CLI: `--enum` now makes the field use the generated enum (previously the
  enum was emitted but the field stayed `String`). Enum names are prefixed
  with the class name (`UserPlan`), `id` never becomes an enum, and only
  fields whose values repeat across documents qualify.
- `@FirestoreEntity` builder: fields are taken from the named parameters of
  the unnamed constructor; positional parameters are rejected with an error.
  Nested entities are read through `Nested.fromFirestore(map)`.

### Fixes
- `@FirestoreEntity` builder no longer emits a duplicate `part of` directive
  (the output did not compile), and `build.yaml` now uses the
  `source_gen:combining_builder` correctly.
- Nullable lists, nested objects, enums and `DateTime` are handled with `?.`
  in `toFirestore()`.
- `double` fields accept integers returned by Firestore.
- `DateTime` fields accept a `Timestamp`, an ISO-8601 string, a `DateTime`
  or epoch milliseconds (`firestoreDateTime`).
- CLI: follows `nextPageToken` (new `--max-docs`, default 1000); fields with
  `null` values become nullable instead of `dynamic`; empty arrays no longer
  force `List<dynamic>`; Firestore keys that are not valid Dart identifiers
  (for example `last-login`) are renamed while keeping the original key.

### Added
- `@FirestoreEntity` builder: constructor default values are used for
  missing keys, and `Map<String, X>` values are converted like list elements.
- CLI: `fromFirestore(map, {String? id})` factory on generated classes (the
  document ID is taken from `id`, falling back to `map['id']`). A document
  field that is itself named `id` is generated as `idField`, `--class-name` option,
  and support for `nullValue`, `referenceValue`, `bytesValue`,
  `geoPointValue` and nested maps/arrays.
- `firestoreDateTime` runtime helper.
- API documentation, example package and tests.

### Removed
- Dependencies on `http` (replaced by `dart:io`) and `meta`.

## 0.0.2+2-pre
- coffie button image path fixed in README.md

## 0.0.2+1-pre
- image paths fixed in README.md

## 0.0.2-pre
- image assets and README updates

## 0.0.1-pre
- I just made something that looked like it
