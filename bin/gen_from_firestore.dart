// Generates a Dart entity class (and its Firestore converters) by sampling
// documents from a Firestore collection.
//
// Run `dart run firestore_entity_gen:gen_from_firestore --help` for usage.

import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:firestore_entity_gen/src/cli/entity_from_documents.dart';

Future<String?> _accessToken(String? serviceAccount) async {
  final env = <String, String>{
    'GOOGLE_APPLICATION_CREDENTIALS': ?serviceAccount,
  };
  try {
    final result = await Process.run('gcloud', [
      'auth',
      'application-default',
      'print-access-token',
    ], environment: env);
    if (result.exitCode != 0) return null;
    return (result.stdout as String).trim();
  } on ProcessException {
    return null;
  }
}

Future<List<Map<String, dynamic>>> _fetchDocuments({
  required String project,
  required String database,
  required String collection,
  required String token,
  required int maxDocuments,
}) async {
  final client = HttpClient();
  final docs = <Map<String, dynamic>>[];
  String? pageToken;
  try {
    do {
      final pageSize = (maxDocuments - docs.length).clamp(1, 300);
      final url = Uri.https(
        'firestore.googleapis.com',
        '/v1/projects/$project/databases/$database/documents/$collection',
        {'pageSize': '$pageSize', 'pageToken': ?pageToken},
      );
      final request = await client.getUrl(url);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) {
        throw HttpException(
          'Failed to fetch documents: ${response.statusCode} $body',
          uri: url,
        );
      }
      final json = jsonDecode(body) as Map<String, dynamic>;
      docs.addAll(
        (json['documents'] as List? ?? const []).cast<Map<String, dynamic>>(),
      );
      pageToken = json['nextPageToken'] as String?;
    } while (pageToken != null && docs.length < maxDocuments);
  } finally {
    client.close();
  }
  return docs;
}

Future<void> main(List<String> args) async {
  final parser = ArgParser()
    ..addOption('project', abbr: 'p', help: 'GCP project id.')
    ..addOption(
      'database',
      abbr: 'd',
      defaultsTo: '(default)',
      help: 'Firestore database id.',
    )
    ..addOption(
      'collection',
      abbr: 'c',
      help:
          'Collection id or subcollection path, e.g. users/u1/posts (required).',
    )
    ..addOption(
      'out',
      abbr: 'o',
      defaultsTo: 'lib/generated',
      help: 'Output directory.',
    )
    ..addOption(
      'class-name',
      help: 'Name of the generated class (default: singular of collection).',
    )
    ..addOption(
      'json-file',
      abbr: 'j',
      help:
          'Read documents from a local JSON file (an array of Firestore REST '
          'documents) instead of calling the REST API.',
    )
    ..addOption(
      'max-docs',
      defaultsTo: '1000',
      help: 'Maximum number of documents to sample via REST.',
    )
    ..addFlag(
      'enum',
      negatable: false,
      help: 'Generate enums for String fields with few distinct values.',
    )
    ..addOption(
      'enum-threshold',
      defaultsTo: '20',
      help: 'Max distinct values for a field to become an enum.',
    )
    ..addOption(
      'service-account',
      help:
          'Service account JSON passed to gcloud as '
          'GOOGLE_APPLICATION_CREDENTIALS.',
    )
    ..addFlag('help', abbr: 'h', negatable: false, help: 'Show this help.');

  final ArgResults opts;
  try {
    opts = parser.parse(args);
  } on FormatException catch (e) {
    stderr
      ..writeln(e.message)
      ..writeln(parser.usage);
    exit(64);
  }
  if (opts.flag('help')) {
    stdout
      ..writeln(
        'Usage: dart run firestore_entity_gen:gen_from_firestore '
        '-p <project> -c <collection> [options]',
      )
      ..writeln(parser.usage);
    return;
  }

  final collection = opts.option('collection');
  if (collection == null || collection.isEmpty) {
    stderr.writeln('--collection is required.');
    exit(64);
  }

  final List<Map<String, dynamic>> docs;
  final jsonFile = opts.option('json-file');
  if (jsonFile != null) {
    final parsed = jsonDecode(File(jsonFile).readAsStringSync());
    if (parsed is! List) {
      stderr.writeln('--json-file must contain a JSON array of documents.');
      exit(65);
    }
    docs = parsed.cast<Map<String, dynamic>>();
  } else {
    final project = opts.option('project');
    if (project == null) {
      stderr.writeln('--project is required unless --json-file is given.');
      exit(64);
    }
    final token = await _accessToken(opts.option('service-account'));
    if (token == null) {
      stderr.writeln(
        'Failed to get an access token via gcloud. Install the Google Cloud '
        'CLI and run `gcloud auth application-default login`.',
      );
      exit(1);
    }
    try {
      docs = await _fetchDocuments(
        project: project,
        database: opts.option('database')!,
        collection: collection,
        token: token,
        maxDocuments: int.tryParse(opts.option('max-docs')!) ?? 1000,
      );
    } on HttpException catch (e) {
      stderr.writeln(e.message);
      exit(1);
    }
  }

  if (docs.isEmpty) {
    stderr.writeln('No documents found in collection "$collection".');
    exit(1);
  }

  final generated = generateEntity(
    collection: collection,
    documents: docs,
    className: opts.option('class-name'),
    emitEnums: opts.flag('enum'),
    enumThreshold: int.tryParse(opts.option('enum-threshold')!) ?? 20,
  );

  final outDir = Directory(opts.option('out')!)..createSync(recursive: true);
  final libFile = File('${outDir.path}/${generated.libFileName}')
    ..writeAsStringSync(generated.libSource);
  final partFile = File('${outDir.path}/${generated.partFileName}')
    ..writeAsStringSync(generated.partSource);
  stdout.writeln(
    'Generated ${libFile.path} and ${partFile.path} '
    'from ${docs.length} documents.',
  );
}
