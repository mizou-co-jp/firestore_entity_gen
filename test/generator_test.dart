import 'dart:io';

import 'package:build/build.dart' show BuilderOptions;
import 'package:build_test/build_test.dart';
import 'package:firestore_entity_gen/builder.dart';
import 'package:test/test.dart';

const _input = r'''
import 'package:firestore_entity_gen/firestore_entity_gen.dart';

part 'user.g.dart';

enum Role { admin, member }

@FirestoreEntity(collection: 'users')
class Address {
  final String city;
  Address({required this.city});
  factory Address.fromFirestore(Map<String, dynamic> map) =>
      _$AddressFromFirestore(map);
}

@FirestoreEntity(collection: 'users')
class User {
  final String id;
  final int age;
  final double score;
  final bool? active;
  final Role role;
  final DateTime createdAt;
  final DateTime? deletedAt;
  final List<String> tags;
  final List<Address>? addresses;
  final Map<String, dynamic> extra;
  final Address home;

  User({
    required this.id,
    required this.age,
    required this.score,
    this.active,
    required this.role,
    required this.createdAt,
    this.deletedAt,
    required this.tags,
    this.addresses,
    required this.extra,
    required this.home,
  });
}
''';

Future<TestBuilderResult> _build(
  String path,
  String source, {
  void Function(String)? onLog,
  Map<String, Object>? outputs,
}) async {
  final readerWriter = TestReaderWriter(rootPackage: 'a');
  await readerWriter.testing.loadIsolateSources();
  return testBuilder(
    firestoreEntityBuilder(BuilderOptions.empty),
    {'a|lib/$path': source},
    rootPackage: 'a',
    readerWriter: readerWriter,
    outputs: outputs,
    onLog: onLog == null ? null : (r) => onLog(r.message),
  );
}

/// Runs the builder on [source] and returns the generated part.
Future<String> _generate(String source) async {
  late String actual;
  await _build(
    'm.dart',
    source,
    outputs: {
      'a|lib/m.firestore_entity_gen.g.part': decodedMatches(
        predicate<String>((s) {
          actual = s;
          return true;
        }),
      ),
    },
  );
  return actual;
}

void main() {
  test('generates converters matching the golden file', () async {
    final golden = File('test/goldens/user.g.part');
    late String actual;
    await _build(
      'user.dart',
      _input,
      outputs: {
        'a|lib/user.firestore_entity_gen.g.part': decodedMatches(
          predicate<String>((s) {
            actual = s;
            return true;
          }),
        ),
      },
    );
    if (Platform.environment['UPDATE_GOLDENS'] == '1') {
      golden.writeAsStringSync(actual);
    }
    expect(actual, golden.readAsStringSync());
  });

  test('rejects annotations on non-class elements', () async {
    final logs = <String>[];
    await _build('bad.dart', '''
import 'package:firestore_entity_gen/firestore_entity_gen.dart';
part 'bad.g.dart';
@FirestoreEntity()
const notAClass = 1;
''', onLog: logs.add);
    expect(logs.join('\n'), contains('can only be applied to classes'));
  });

  test('uses constructor defaults when the key is missing', () async {
    final out = await _generate('''
import 'package:firestore_entity_gen/firestore_entity_gen.dart';
part 'm.g.dart';
@FirestoreEntity()
class M {
  final int count;
  final String? label;
  const M({this.count = 0, this.label = 'x'});
}
''');
    expect(
      out,
      contains("count: map['count'] == null ? 0 : (map['count'] as int)"),
    );
    expect(
      out,
      contains(
        "label: map.containsKey('label') ? (map['label'] as String?) : 'x'",
      ),
    );
  });

  test('converts Map<String, X> values like list elements', () async {
    final out = await _generate('''
import 'package:firestore_entity_gen/firestore_entity_gen.dart';
part 'm.g.dart';
enum Level { low, high }
@FirestoreEntity()
class M {
  final Map<String, Level> levels;
  final Map<String, double>? weights;
  const M({required this.levels, this.weights});
}
''');
    expect(
      out,
      contains("'levels': levels.map((k, v) => MapEntry(k, v.name))"),
    );
    expect(
      out,
      contains("MapEntry(k as String, Level.values.byName(v as String))"),
    );
    expect(out, contains('MapEntry(k as String, (v as num).toDouble())'));
  });
}
