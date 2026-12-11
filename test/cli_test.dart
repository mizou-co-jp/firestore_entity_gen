import 'dart:convert';
import 'dart:io';

import 'package:firestore_entity_gen/src/cli/entity_from_documents.dart';
import 'package:test/test.dart';

/// Builds a Firestore REST document from plain Dart values.
Map<String, dynamic> restDoc(String path, Map<String, Object?> fields) {
  Map<String, dynamic> encode(Object? v) => switch (v) {
    null => {'nullValue': null},
    String s => {'stringValue': s},
    bool b => {'booleanValue': b},
    int i => {'integerValue': '$i'},
    double d => {'doubleValue': d},
    List l => {
      'arrayValue': {'values': l.map(encode).toList()},
    },
    _ => throw ArgumentError(v),
  };
  return {
    'name': 'projects/p/databases/(default)/documents/$path',
    'fields': {for (final e in fields.entries) e.key: encode(e.value)},
  };
}

void main() {
  final docs =
      (jsonDecode(File('test/fixtures/users.json').readAsStringSync()) as List)
          .cast<Map<String, dynamic>>();

  test('generates entity sources matching the golden files', () {
    final generated = generateEntity(
      collection: 'users',
      documents: docs,
      emitEnums: true,
    );
    expect(generated.libFileName, 'users.dart');
    expect(generated.partFileName, 'users.firestore.dart');
    final libGolden = File('test/goldens/users.dart.golden');
    final partGolden = File('test/goldens/users.firestore.dart.golden');
    if (Platform.environment['UPDATE_GOLDENS'] == '1') {
      libGolden.writeAsStringSync(generated.libSource);
      partGolden.writeAsStringSync(generated.partSource);
    }
    expect(generated.libSource, libGolden.readAsStringSync());
    expect(generated.partSource, partGolden.readAsStringSync());
  });

  test('decodes Firestore REST values', () {
    final decoded = decodeFirestoreDocument(docs.first);
    expect(decoded['id'], 'alice');
    expect(decoded['age'], 30);
    expect(decoded['createdAt'], DateTime.utc(2024, 1, 2, 3, 4, 5));
    expect(decoded['profile'], {'bio': 'hi'});
    expect(decoded['last-login'], isNull);
  });

  test('turns Firestore keys into valid Dart identifiers', () {
    expect(dartIdentifier('last-login'), 'lastLogin');
    expect(dartIdentifier('class'), 'class_');
    expect(dartIdentifier('1st'), 'f1st');
    expect(dartIdentifier('_private'), 'private');
  });

  test('--enum skips values that clash with enum members', () {
    final g = generateEntity(
      collection: 'items',
      documents: [
        for (final (i, v) in ['name', 'name', 'index', 'a', 'a'].indexed)
          restDoc('items/$i', {'kind': v, 'size': i.isEven ? 'big' : 'small'}),
      ],
      emitEnums: true,
    );
    expect(g.libSource, contains('final String kind;'));
    expect(g.libSource, contains('final ItemSize size;'));
  });

  test('numbers Dart names when keys collide', () {
    final g = generateEntity(
      collection: 'items',
      documents: [
        restDoc('items/1', {
          'created_at': 'a',
          'createdAt': 'b',
          '_count': 1,
          'count': 2,
        }),
      ],
    );
    expect(g.libSource, contains('final String createdAt;'));
    expect(g.libSource, contains('final String createdAt2;'));
    expect(g.partSource, contains("createdAt2: map['created_at']"));
    expect(g.partSource, contains("count2: map['_count']"));
  });

  test('arrays containing null get nullable element types', () {
    final g = generateEntity(
      collection: 'items',
      documents: [
        restDoc('items/1', {
          'tags': ['a', null],
          'scores': [1.5, null],
        }),
        restDoc('items/2', {
          'tags': ['b'],
          'scores': [2.5],
        }),
      ],
    );
    expect(g.libSource, contains('final List<String?> tags;'));
    expect(g.libSource, contains('final List<double?> scores;'));
    expect(g.partSource, contains("List<String?>.from(map['tags'] as List)"));
    expect(g.partSource, contains('(e as num?)?.toDouble()'));
  });

  test('a document field named id becomes idField; the document ID wins', () {
    final g = generateEntity(
      collection: 'items',
      documents: [
        restDoc('items/doc1', {'id': 42}),
      ],
    );
    expect(g.libSource, contains('final String id;'));
    expect(g.libSource, contains('final int idField;'));
    expect(g.partSource, contains("id: id ?? map['id'] as String"));
    expect(g.partSource, contains("idField: map['id'] as int"));
    expect(g.partSource, contains("'id': idField"));
    expect(
      decodeFirestoreDocument(restDoc('items/doc1', {'id': 42}))['id'],
      'doc1',
    );
  });

  test(
    'names files and class after the last segment of a subcollection path',
    () {
      final g = generateEntity(
        collection: 'users/u1/posts',
        documents: [
          restDoc('users/u1/posts/p1', {'title': 't'}),
        ],
      );
      expect(g.libFileName, 'posts.dart');
      expect(g.partFileName, 'posts.firestore.dart');
      expect(g.libSource, contains('class Post {'));
    },
  );
}
