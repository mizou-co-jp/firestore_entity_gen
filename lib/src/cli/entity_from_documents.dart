// Code generation used by `bin/gen_from_firestore.dart`.
//
// Kept under `lib/src` so it can be unit tested; it is not part of the public
// API of the package.

import 'package:dart_style/dart_style.dart';

/// Decodes a single Firestore REST `Value` object
/// (https://firebase.google.com/docs/firestore/reference/rest/v1/Value)
/// into a plain Dart value.
Object? decodeFirestoreValue(Object? value) {
  if (value is! Map) return null;
  if (value.containsKey('nullValue')) return null;
  if (value.containsKey('stringValue')) return value['stringValue'] as String;
  if (value.containsKey('booleanValue')) return value['booleanValue'] as bool;
  if (value.containsKey('integerValue')) {
    return int.parse(value['integerValue'].toString());
  }
  if (value.containsKey('doubleValue')) {
    return (value['doubleValue'] as num).toDouble();
  }
  if (value.containsKey('timestampValue')) {
    return DateTime.parse(value['timestampValue'] as String);
  }
  if (value.containsKey('referenceValue')) {
    return value['referenceValue'] as String;
  }
  if (value.containsKey('bytesValue')) return value['bytesValue'] as String;
  if (value.containsKey('geoPointValue')) {
    return Map<String, dynamic>.from(value['geoPointValue'] as Map);
  }
  if (value.containsKey('mapValue')) {
    final fields = (value['mapValue'] as Map)['fields'] as Map? ?? const {};
    return <String, dynamic>{
      for (final e in fields.entries)
        e.key as String: decodeFirestoreValue(e.value),
    };
  }
  if (value.containsKey('arrayValue')) {
    final values = (value['arrayValue'] as Map)['values'] as List? ?? const [];
    return values.map(decodeFirestoreValue).toList();
  }
  return null;
}

/// Decodes a Firestore REST `Document` into a map of field values.
///
/// The document ID (last segment of `name`) is stored under the `id` key.
/// It takes priority over a field that is itself named `id`.
Map<String, Object?> decodeFirestoreDocument(Map<String, dynamic> doc) {
  final result = decodeFirestoreFields(doc);
  final name = doc['name'];
  if (name is String && name.isNotEmpty) {
    result['id'] = name.split('/').last;
  }
  return result;
}

/// Decodes only the `fields` of a Firestore REST `Document`.
Map<String, Object?> decodeFirestoreFields(Map<String, dynamic> doc) {
  final fields = doc['fields'] as Map<String, dynamic>? ?? const {};
  return {
    for (final MapEntry(:key, :value) in fields.entries)
      key: decodeFirestoreValue(value),
  };
}

/// The two Dart sources produced for one collection.
class GeneratedEntity {
  /// File name (without directory) of the entity class, e.g. `users.dart`.
  final String libFileName;

  /// File name of the part file, e.g. `users.firestore.dart`.
  final String partFileName;

  /// Contents of [libFileName].
  final String libSource;

  /// Contents of [partFileName].
  final String partSource;

  /// Creates a result.
  const GeneratedEntity({
    required this.libFileName,
    required this.partFileName,
    required this.libSource,
    required this.partSource,
  });
}

class _Field {
  _Field(this.key) : name = dartIdentifier(key);

  /// The synthetic field holding the document ID.
  _Field.documentId() : key = 'id', name = 'id', isDocumentId = true;

  bool isDocumentId = false;

  final String key;
  String name;
  final Set<String> types = {};
  int present = 0;
  bool sawNull = false;
  final Set<String> strings = {};
  String? enumName;
}

const _reserved = {
  'abstract', 'as', 'assert', 'async', 'await', 'break', 'case', 'catch', //
  'class', 'const', 'continue', 'default', 'deferred', 'do', 'dynamic',
  'else', 'enum', 'export', 'extends', 'extension', 'external', 'factory',
  'false', 'final', 'finally', 'for', 'get', 'if', 'implements', 'import',
  'in', 'interface', 'is', 'late', 'library', 'mixin', 'new', 'null', 'on',
  'operator', 'part', 'required', 'rethrow', 'return', 'set', 'static',
  'super', 'switch', 'sync', 'this', 'throw', 'true', 'try', 'typedef', 'var',
  'void', 'while', 'with', 'yield',
};

// Names an enum value cannot take: they clash with members every enum has.
const _enumMemberNames = {
  'values', 'name', 'index', 'hashCode', 'toString', 'runtimeType', //
  'noSuchMethod',
};

final _identRe = RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$');

/// Converts an arbitrary Firestore field key into a valid, public Dart
/// identifier (lowerCamelCase for keys that need rewriting).
String dartIdentifier(String key) {
  var name = key;
  // snake_case keys become lowerCamelCase too (`created_at` -> `createdAt`).
  if (!_identRe.hasMatch(name) ||
      key.replaceFirst(RegExp('^_+'), '').contains('_')) {
    final parts = key
        .split(RegExp(r'[^A-Za-z0-9]+'))
        .where((p) => p.isNotEmpty);
    name = parts.indexed
        .map((e) => e.$1 == 0 ? e.$2 : _capitalize(e.$2))
        .join();
    if (name.isEmpty) name = 'field';
    if (RegExp(r'^[0-9]').hasMatch(name)) name = 'f$name';
  }
  while (name.startsWith('_')) {
    name = name.substring(1);
  }
  if (name.isEmpty) name = 'field';
  if (_reserved.contains(name)) name = '${name}_';
  return name;
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// `android_apps` / `android-apps` / `AndroidApps` -> `AndroidApps`.
String pascalCase(String s) =>
    s.split(RegExp(r'[^A-Za-z0-9]+')).map(_capitalize).join();

/// Naive singular form: drops one trailing `s` (`Users` -> `User`).
String singularPascalCase(String s) {
  final base = pascalCase(s);
  return base.length > 1 && base.endsWith('s')
      ? base.substring(0, base.length - 1)
      : base;
}

String _typeOf(Object v) {
  if (v is String) return 'String';
  if (v is bool) return 'bool';
  if (v is int) return 'int';
  if (v is double) return 'double';
  if (v is DateTime) return 'DateTime';
  if (v is Map) return 'Map<String, dynamic>';
  if (v is List) {
    if (v.every((e) => e == null)) return _emptyList;
    final element = _merge({
      for (final e in v)
        if (e != null) _typeOf(e),
    });
    final hasNull = v.contains(null) && element != 'dynamic';
    return 'List<$element${hasNull ? '?' : ''}>';
  }
  return 'dynamic';
}

// Marker for an empty list: compatible with any `List<T>`.
const _emptyList = 'List<>';

String _merge(Set<String> input) {
  var types = input;
  if (types.contains(_emptyList)) {
    types = {...types}..remove(_emptyList);
    if (types.isEmpty) return 'List<dynamic>';
  }
  if (types.isEmpty) return 'dynamic';
  if (types.length == 1) return types.first;
  if (types.length == 2 && types.containsAll(['int', 'double'])) {
    return 'double';
  }
  if (types.every((t) => t.startsWith('List<'))) {
    // `List<int>` and `List<int?>` merge to `List<int?>`.
    final elements = {
      for (final t in types) t.substring(5, t.length - 1).replaceAll('?', ''),
    };
    if (elements.length == 1) return 'List<${elements.single}?>';
    return 'List<dynamic>';
  }
  return 'dynamic';
}

/// Infers an entity class from Firestore REST [documents] of [collection]
/// and returns the generated sources.
///
/// * [className] overrides the class name (default: singular PascalCase of
///   the collection id).
/// * When [emitEnums] is true, `String` fields (other than `id`) whose values
///   are all valid identifiers, repeat across documents, and have at most
///   [enumThreshold] distinct values become enums.
GeneratedEntity generateEntity({
  required String collection,
  required List<Map<String, dynamic>> documents,
  String? className,
  bool emitEnums = false,
  int enumThreshold = 20,
}) {
  // `users/u1/posts` (a subcollection path) is named after `posts`.
  final collectionId = collection
      .split('/')
      .lastWhere((s) => s.isNotEmpty, orElse: () => collection);
  final cls = className ?? singularPascalCase(collectionId);
  final baseName = collectionId.toLowerCase();
  final libFileName = '$baseName.dart';
  // Not `.g.dart`: build_runner owns that suffix and would delete the file.
  final partFileName = '$baseName.firestore.dart';

  final fields = <String, _Field>{};
  for (final doc in documents) {
    final decoded = decodeFirestoreFields(doc);
    for (final MapEntry(:key, :value) in decoded.entries) {
      final f = fields.putIfAbsent(key, () => _Field(key));
      f.present++;
      if (value == null) {
        f.sawNull = true;
      } else {
        f.types.add(_typeOf(value));
        if (value is String) f.strings.add(value);
      }
    }
  }
  // The document ID is always `id`. A field that is itself called `id` is
  // kept as `idField` (still stored under the `id` key in Firestore).
  final idField = fields['id']?..name = 'idField';
  final documentId = _Field.documentId()
    ..types.add('String')
    ..present = documents.length;

  final sorted = [
    documentId,
    ...fields.values.toList()..sort((a, b) => a.key.compareTo(b.key)),
  ];
  _resolveNameClashes(sorted);

  String baseType(_Field f) => f.enumName ?? _merge(f.types);
  bool isNullable(_Field f) {
    final t = baseType(f);
    return t != 'dynamic' && (f.sawNull || f.present < documents.length);
  }

  String fullType(_Field f) => '${baseType(f)}${isNullable(f) ? '?' : ''}';

  if (emitEnums) {
    for (final f in sorted) {
      if (f.isDocumentId || _merge(f.types) != 'String') continue;
      // Only fields whose values repeat look like a fixed set of options.
      if (f.strings.isEmpty || f.strings.length >= f.present) continue;
      if (f.strings.length > enumThreshold) continue;
      final ok = f.strings.every(
        (v) =>
            _identRe.hasMatch(v) &&
            !_reserved.contains(v) &&
            !_enumMemberNames.contains(v),
      );
      if (ok) f.enumName = '$cls${pascalCase(f.name)}';
    }
  }

  final lib = StringBuffer()
    ..writeln('// GENERATED by firestore_entity_gen (gen_from_firestore).')
    ..writeln('// Re-run the CLI to regenerate; manual edits will be lost.')
    ..writeln()
    ..writeln(
      "import 'package:firestore_entity_gen/firestore_entity_gen.dart';",
    )
    ..writeln()
    ..writeln("part '$partFileName';")
    ..writeln()
    ..writeln('/// Entity for documents in the `$collection` collection.')
    ..writeln('///')
    ..writeln('/// [id] holds the Firestore document ID.')
    ..writeln('class $cls {');
  for (final f in sorted) {
    if (f.name != f.key) lib.writeln("  /// Firestore field `${f.key}`.");
    lib.writeln('  final ${fullType(f)} ${f.name};');
  }
  lib
    ..writeln()
    ..writeln('  /// Creates a [$cls].')
    ..writeln('  const $cls({');
  for (final f in sorted) {
    lib.writeln('    ${isNullable(f) ? '' : 'required '}this.${f.name},');
  }
  lib
    ..writeln('  });')
    ..writeln()
    ..writeln('  /// Creates a [$cls] from a Firestore document map.')
    ..writeln('  ///')
    ..writeln('  /// Pass the document ID as [id], e.g.')
    ..writeln(
      '  /// `$cls.fromFirestore(snapshot.data()!, id: snapshot.id)`. Without',
    )
    ..writeln("  /// it, the ID is read from `map['id']`.")
    ..writeln(
      '  factory $cls.fromFirestore(Map<String, dynamic> map, {String? id}) =>',
    )
    ..writeln('      _\$${cls}FromFirestore(map, id);')
    ..writeln('}');

  final part = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND')
    ..writeln()
    ..writeln("part of '$libFileName';")
    ..writeln();
  for (final f in sorted.where((f) => f.enumName != null)) {
    final values = f.strings.toList()..sort();
    part
      ..writeln('/// Values of the `${f.key}` field.')
      ..writeln('enum ${f.enumName} { ${values.join(', ')} }')
      ..writeln();
  }
  part
    ..writeln('/// Serialization of [$cls] to Firestore.')
    ..writeln('extension ${cls}FirestoreExtension on $cls {')
    ..writeln('  /// Converts this object to a Firestore-compatible map.')
    ..writeln('  Map<String, dynamic> toFirestore() => <String, dynamic>{');
  for (final f in sorted) {
    // The document ID is not document data when a real `id` field exists.
    if (f.isDocumentId && idField != null) continue;
    final q = isNullable(f) ? '?' : '';
    final t = baseType(f);
    String expr;
    if (f.enumName != null) {
      expr = '${f.name}$q.name';
    } else if (t == 'DateTime') {
      expr = '${f.name}$q.toIso8601String()';
    } else if (t == 'List<DateTime>') {
      expr = '${f.name}$q.map((e) => e.toIso8601String()).toList()';
    } else if (t == 'List<DateTime?>') {
      expr = '${f.name}$q.map((e) => e?.toIso8601String()).toList()';
    } else {
      expr = f.name;
    }
    part.writeln("    '${_escape(f.key)}': $expr,");
  }
  part
    ..writeln('  };')
    ..writeln('}')
    ..writeln()
    ..writeln(
      '$cls _\$${cls}FromFirestore(Map<String, dynamic> map, String? id) =>',
    )
    ..writeln('    $cls(');
  for (final f in sorted) {
    if (f.isDocumentId) {
      part.writeln("  id: id ?? map['id'] as String,");
      continue;
    }
    final src = "map['${_escape(f.key)}']";
    final nullable = isNullable(f);
    final t = baseType(f);
    String wrap(String inner) =>
        nullable ? '$src == null ? null : $inner' : inner;
    String expr;
    if (f.enumName != null) {
      expr = wrap('${f.enumName}.values.byName($src as String)');
    } else if (t == 'double') {
      expr = nullable
          ? '($src as num?)?.toDouble()'
          : '($src as num).toDouble()';
    } else if (t == 'String' || t == 'int' || t == 'bool') {
      expr = '$src as ${fullType(f)}';
    } else if (t == 'DateTime') {
      expr = wrap('firestoreDateTime($src)');
    } else if (t == 'Map<String, dynamic>') {
      expr = wrap('Map<String, dynamic>.from($src as Map)');
    } else if (t == 'List<DateTime>') {
      expr = wrap('($src as List).map(firestoreDateTime).toList()');
    } else if (t == 'List<double>') {
      expr = wrap('($src as List).map((e) => (e as num).toDouble()).toList()');
    } else if (t == 'List<DateTime?>') {
      expr = wrap(
        '($src as List).map((e) => e == null ? null : firestoreDateTime(e))'
        '.toList()',
      );
    } else if (t == 'List<double?>') {
      expr = wrap(
        '($src as List).map((e) => (e as num?)?.toDouble()).toList()',
      );
    } else if (t.startsWith('List<')) {
      final arg = t.substring(5, t.length - 1);
      expr = wrap('$t.from($src as List)');
      if (arg == 'dynamic') expr = wrap('List<dynamic>.from($src as List)');
    } else {
      expr = src;
    }
    part.writeln('  ${f.name}: $expr,');
  }
  part.writeln(');');

  final formatter = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  );
  return GeneratedEntity(
    libFileName: libFileName,
    partFileName: partFileName,
    libSource: formatter.format(lib.toString()),
    partSource: formatter.format(part.toString()),
  );
}

/// Makes Dart names unique when several keys map to the same identifier
/// (`created_at` and `createdAt`). Keys that are already valid names keep
/// them; the others get `2`, `3`, ... appended.
void _resolveNameClashes(List<_Field> sorted) {
  final used = <String>{};
  final ordered = [
    ...sorted.where((f) => f.isDocumentId),
    ...sorted.where(
      (f) => !f.isDocumentId && (f.name == f.key || f.name == 'idField'),
    ),
    ...sorted.where(
      (f) => !f.isDocumentId && f.name != f.key && f.name != 'idField',
    ),
  ];
  for (final f in ordered) {
    final base = f.name;
    var n = 2;
    while (!used.add(f.name)) {
      f.name = '$base${n++}';
    }
  }
}

String _escape(String s) =>
    s.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$');
