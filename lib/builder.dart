/// The `build_runner` entry point for `firestore_entity_gen`.
///
/// Configured in this package's `build.yaml`; users do not import it.
library;

import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'src/firestore_entity_generator.dart';

/// Creates the builder that generates Firestore converters for classes
/// annotated with `@FirestoreEntity`.
Builder firestoreEntityBuilder(BuilderOptions options) => SharedPartBuilder([
  const FirestoreEntityGenerator(),
], 'firestore_entity_gen');
