import 'dart:convert';
import 'dart:io';

import 'package:firestore_entity_gen/src/cli/entity_from_documents.dart';
import 'package:test/test.dart';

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
}
