import 'package:checked_json/checked_json.dart';
import 'package:is_shapes/is_shapes.dart';
import 'package:test/test.dart';

ActorId _id(String s) => ActorId.parse(s)!;
PersonName _name(String s) => PersonName.parse(s)!;

final _hartSlack = _id('slack:T01/U9');
final _hartTeams = _id('teams:acme/4f2');
final _beaSlack = _id('slack:T01/U7');

TypeMatcher<JsonFieldException> _faultAt(String path) =>
    isA<JsonFieldException>().having((e) => '${e.path}', 'path', path);

void main() {
  group('PersonName', () {
    test('parse reads a lower-case letter, then letters, digits, hyphens', () {
      for (final s in ['hart', 'a', 'bea-2', 'x0']) {
        expect(PersonName.parse(s)?.value, s);
        expect(PersonName.parse(s)?.toJson(), s);
      }
    });

    test('parse refuses anything else', () {
      for (final s in ['', 'Hart', '2bea', '-a', 'a_b', 'a b', 'slack:x']) {
        expect(PersonName.parse(s), isNull, reason: s);
      }
    });

    test('equal to a name with the same text', () {
      expect(_name('hart'), _name('hart'));
      expect(_name('hart').hashCode, _name('hart').hashCode);
      expect(_name('hart'), isNot(_name('bea')));
    });
  });

  group('RuleName', () {
    test('parse reads a lower-case letter, then letters, digits, hyphens', () {
      for (final s in ['hart-opus-anywhere', 'a', 'row-2']) {
        expect(RuleName.parse(s)?.value, s);
        expect(RuleName.parse(s)?.toJson(), s);
      }
    });

    test('parse refuses anything else', () {
      for (final s in ['', 'Hart', '2row', '-a', 'a_b', 'a b', 'rule:x']) {
        expect(RuleName.parse(s), isNull, reason: s);
      }
    });

    test('equal to a rule name with the same text, never to a person', () {
      expect(RuleName.parse('hart'), RuleName.parse('hart'));
      expect(RuleName.parse('hart').hashCode, RuleName.parse('hart').hashCode);
      expect(RuleName.parse('hart'), isNot(RuleName.parse('bea')));
      expect(RuleName.parse('hart'), isNot(PersonName.parse('hart')));
    });
  });

  group('PersonAccounts', () {
    final list = PersonAccounts.of({
      _name('hart'): {_hartSlack, _hartTeams},
      _name('bea'): {_beaSlack},
    });

    test('finds the person an account is under', () {
      expect(list.personOf(_hartSlack), _name('hart'));
      expect(list.personOf(_hartTeams), _name('hart'));
      expect(list.personOf(_beaSlack), _name('bea'));
      expect(list.personOf(_id('slack:T01/U0')), isNull);
    });

    test('gives each person their accounts, and null for anyone else', () {
      expect(list.accountsOf(_name('hart')), {_hartSlack, _hartTeams});
      expect(list.accountsOf(_name('cy')), isNull);
      expect(list.people, [_name('hart'), _name('bea')]);
    });

    test('of refuses an account under two people', () {
      expect(
        () => PersonAccounts.of({
          _name('hart'): {_hartSlack},
          _name('bea'): {_hartSlack},
        }),
        throwsArgumentError,
      );
    });

    test('of refuses a person with no account', () {
      expect(() => PersonAccounts.of({_name('hart'): {}}), throwsArgumentError);
    });

    test('a later change to the map given is not seen', () {
      final hart = {_hartSlack};
      final held = PersonAccounts.of({_name('hart'): hart});
      hart.add(_beaSlack);
      expect(held.accountsOf(_name('hart')), {_hartSlack});
      expect(
        () => held.accountsOf(_name('hart'))!.add(_beaSlack),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('reads back what it writes', () {
      final json = JsonObject.decode(
        '{"hart": ["slack:T01/U9", "teams:acme/4f2"], "bea": ["slack:T01/U7"]}',
      );
      final read = PersonAccounts.fromJson(json);
      expect(read, list);
      expect(read.hashCode, list.hashCode);
      expect(read.toJson(), json);
      expect(PersonAccounts.fromJson(list.toJson()), list);
    });

    test('equal whatever order people and accounts come in', () {
      final reordered = PersonAccounts.of({
        _name('bea'): {_beaSlack},
        _name('hart'): {_hartTeams, _hartSlack},
      });
      expect(reordered, list);
      expect(reordered.hashCode, list.hashCode);
      expect(
        PersonAccounts.of({
          _name('hart'): {_hartSlack, _hartTeams, _beaSlack},
        }),
        isNot(list),
      );
    });

    test('fromJson names the part at fault by position', () {
      PersonAccounts read(String text) =>
          PersonAccounts.fromJson(JsonObject.decode(text));
      expect(
        () => read('{"Hart": ["slack:T01/U9"]}'),
        throwsA(_faultAt('{0}')),
      );
      expect(() => read('{"hart": []}'), throwsA(_faultAt('{0}')));
      expect(() => read('{"hart": "slack:T01/U9"}'), throwsA(_faultAt('{0}')));
      expect(
        () => read('{"hart": ["slack:T01/U9", "U9"]}'),
        throwsA(_faultAt('{0}[1]')),
      );
      expect(
        () => read('{"hart": ["slack:T01/U9", "slack:T01/U9"]}'),
        throwsA(_faultAt('{0}[1]')),
      );
      expect(
        () => read(
          '{"hart": ["slack:T01/U9"], "bea": ["slack:T01/U7", "slack:T01/U9"]}',
        ),
        throwsA(_faultAt('{1}[1]')),
      );
    });

    test('fromJson refusals carry no text from the list', () {
      for (final text in [
        '{"Secret-Key": ["slack:T01/U9"]}',
        '{"hart": ["slack:T01/U9", "secret-value"]}',
        '{"hart": ["slack:T01/U9"], "bea": ["slack:T01/U9"]}',
      ]) {
        expect(
          () => PersonAccounts.fromJson(JsonObject.decode(text)),
          throwsA(
            isA<JsonFieldException>().having(
              (e) => e.message,
              'message',
              allOf(
                isNot(contains('ecret')),
                isNot(contains('hart')),
                isNot(contains('slack:')),
              ),
            ),
          ),
          reason: text,
        );
      }
    });

    test('fromJson names the whole path from where the read began', () {
      final rules = JsonObject.decode(
        '{"people": {"hart": ["slack:T01/U9", "U9"]}}',
      );
      expect(
        () => PersonAccounts.fromJson(rules.object('people')),
        throwsA(_faultAt('people{0}[1]')),
      );
    });
  });
}
