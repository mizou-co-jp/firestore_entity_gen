import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import '../firestore_entity_annotations.dart';

/// A [GeneratorForAnnotation] that emits Firestore converters for classes
/// annotated with [FirestoreEntity].
///
/// For an annotated class `User` it generates:
///
/// * `extension UserFirestoreExtension on User { Map<String, dynamic> toFirestore() }`
/// * `User _$UserFromFirestore(Map<String, dynamic> map)`
///
/// The fields are taken from the named parameters of the class's unnamed
/// constructor, so every parameter must have a matching public getter.
class FirestoreEntityGenerator extends GeneratorForAnnotation<FirestoreEntity> {
  /// Creates the generator.
  const FirestoreEntityGenerator();

  @override
  String generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) {
    if (element is! ClassElement) {
      throw InvalidGenerationSourceError(
        '@FirestoreEntity can only be applied to classes.',
        element: element,
      );
    }
    final className = element.name!;
    final ctor = element.unnamedConstructor;
    if (ctor == null) {
      throw InvalidGenerationSourceError(
        '$className needs an unnamed constructor with named parameters.',
        element: element,
      );
    }
    final params = ctor.formalParameters;
    final positional = params.where((p) => !p.isNamed).toList();
    if (positional.isNotEmpty) {
      throw InvalidGenerationSourceError(
        'The unnamed constructor of $className must use named parameters '
        'only (found positional: ${positional.map((p) => p.name).join(', ')}).',
        element: ctor,
      );
    }

    final buffer = StringBuffer()
      ..writeln('extension ${className}FirestoreExtension on $className {')
      ..writeln('  /// Converts this object to a Firestore-compatible map.')
      ..writeln('  Map<String, dynamic> toFirestore() => <String, dynamic>{');
    for (final p in params) {
      final name = p.name!;
      buffer.writeln("    '$name': ${_toFirestore(name, p.type)},");
    }
    buffer
      ..writeln('  };')
      ..writeln('}')
      ..writeln()
      ..writeln(
        '$className _\$${className}FromFirestore(Map<String, dynamic> map) =>',
      )
      ..writeln('    $className(');
    for (final p in params) {
      final name = p.name!;
      var expr = _fromFirestore("map['$name']", p.type);
      final defaultValue = p.defaultValueCode;
      if (p.hasDefaultValue && defaultValue != null) {
        // Fall back to the constructor's default when the key is missing
        // (or, for non-nullable fields, null).
        expr = _isNullable(p.type)
            ? "map.containsKey('$name') ? ($expr) : $defaultValue"
            : "map['$name'] == null ? $defaultValue : ($expr)";
      }
      buffer.writeln('      $name: $expr,');
    }
    buffer.writeln('    );');
    return buffer.toString();
  }

  static bool _isNullable(DartType t) =>
      t.nullabilitySuffix == NullabilitySuffix.question || t is DynamicType;

  static String _nonNullName(DartType t) {
    final s = t.getDisplayString();
    return s.endsWith('?') ? s.substring(0, s.length - 1) : s;
  }

  static const _dateTime = TypeChecker.fromUrl('dart:core#DateTime');

  static bool _isDateTime(DartType t) => _dateTime.isExactlyType(t);

  static bool _isPassThrough(DartType t) =>
      t is DynamicType ||
      t.isDartCoreString ||
      t.isDartCoreInt ||
      t.isDartCoreDouble ||
      t.isDartCoreNum ||
      t.isDartCoreBool ||
      t.isDartCoreObject ||
      (t is InterfaceType &&
          t.isDartCoreMap &&
          _isPassThrough(t.typeArguments.last));

  /// Expression converting [expr] (of type [t]) to a Firestore value.
  String _toFirestore(String expr, DartType t) {
    if (_isPassThrough(t)) return expr;
    final q = _isNullable(t) ? '?' : '';
    if (t.element is EnumElement) return '$expr$q.name';
    if (_isDateTime(t)) return '$expr$q.toIso8601String()';
    if (t is InterfaceType && t.isDartCoreList) {
      final arg = t.typeArguments.first;
      if (_isPassThrough(arg)) return expr;
      return '$expr$q.map((e) => ${_toFirestore('e', arg)}).toList()';
    }
    if (t is InterfaceType && t.isDartCoreMap) {
      final arg = t.typeArguments.last;
      return '$expr$q.map((k, v) => MapEntry(k, ${_toFirestore('v', arg)}))';
    }
    // Nested entity: relies on its generated `toFirestore()` extension.
    return '$expr$q.toFirestore()';
  }

  /// Expression converting the Firestore value [src] to type [t].
  String _fromFirestore(String src, DartType t) {
    final nullable = _isNullable(t);
    String wrap(String inner) =>
        nullable ? '$src == null ? null : $inner' : inner;

    if (t is DynamicType) return src;
    if (t.isDartCoreDouble) {
      return nullable
          ? '($src as num?)?.toDouble()'
          : '($src as num).toDouble()';
    }
    if (t.isDartCoreString ||
        t.isDartCoreInt ||
        t.isDartCoreNum ||
        t.isDartCoreBool ||
        t.isDartCoreObject) {
      return '$src as ${t.getDisplayString()}';
    }
    final name = _nonNullName(t);
    if (t.element is EnumElement) {
      return wrap('$name.values.byName($src as String)');
    }
    if (_isDateTime(t)) return wrap('firestoreDateTime($src)');
    if (t is InterfaceType && t.isDartCoreMap) {
      final arg = t.typeArguments.last;
      if (arg is DynamicType) {
        return wrap('Map<String, dynamic>.from($src as Map)');
      }
      final argName = arg.getDisplayString();
      return wrap(
        '($src as Map).map<String, $argName>('
        '(k, v) => MapEntry(k as String, ${_fromFirestore('v', arg)}))',
      );
    }
    if (t is InterfaceType && t.isDartCoreList) {
      final arg = t.typeArguments.first;
      final argName = arg.getDisplayString();
      if (arg is DynamicType) return wrap('List<dynamic>.from($src as List)');
      return wrap(
        '($src as List).map<$argName>((e) => ${_fromFirestore('e', arg)})'
        '.toList()',
      );
    }
    // Nested entity: by convention it exposes `fromFirestore`.
    return wrap('$name.fromFirestore(Map<String, dynamic>.from($src as Map))');
  }
}
