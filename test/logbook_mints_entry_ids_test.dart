import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:test/test.dart';

/// The ids named by a logbook entry, and the constructors each may have.
/// None hashes bytes: anything but the logbook hashing an entry could name
/// bytes the logbook stored differently, or never stored. A mission or a
/// trajectory is made from the [EntryId] of the entry that started it.
const _namedByALogbookEntry = {
  'EntryId': ['_'],
  'TurnId': ['_'],
  'MissionId': ['_', 'startedBy'],
  'TrajectoryId': ['_', 'startedBy'],
};

void main() {
  test('no id named by a logbook entry hashes bytes', () {
    final unit = parseString(
      content: File('lib/is_shapes.dart').readAsStringSync(),
    ).unit;
    final classes = {
      for (final c in unit.declarations.whereType<ClassDeclaration>())
        c.namePart.typeName.lexeme: c,
    };
    for (final MapEntry(key: name, value: allowed)
        in _namedByALogbookEntry.entries) {
      final constructors = [
        for (final m in classes[name]!.body.members)
          if (m is ConstructorDeclaration) m.name?.lexeme ?? '',
      ];
      expect(constructors, allowed, reason: name);
    }
  });
}
