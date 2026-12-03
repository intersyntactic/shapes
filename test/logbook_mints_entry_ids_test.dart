import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:test/test.dart';

/// The ids only the logbook mints: anything else hashing bytes into one
/// could name bytes the logbook stored differently, or never stored.
const _mintedByTheLogbook = {'EntryId', 'TurnId'};

void main() {
  test('nothing but parse makes an EntryId or a TurnId', () {
    final unit = parseString(
      content: File('lib/is_shapes.dart').readAsStringSync(),
    ).unit;
    final classes = {
      for (final c in unit.declarations.whereType<ClassDeclaration>())
        c.namePart.typeName.lexeme: c,
    };
    expect(classes.keys, containsAll(_mintedByTheLogbook));
    for (final name in _mintedByTheLogbook) {
      final constructors = [
        for (final m in classes[name]!.body.members)
          if (m is ConstructorDeclaration) m.name?.lexeme ?? '',
      ];
      expect(constructors, ['_'], reason: '$name: only its private one');
    }
  });
}
