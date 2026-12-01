import 'package:is_shapes/is_shapes.dart';
import 'package:is_shapes/testing.dart';
import 'package:test/test.dart';

void main() {
  test('a seed names the same id every time', () {
    expect(fixtureEntryId('a'), fixtureEntryId('a'));
    expect(fixtureTurnId('a'), fixtureTurnId('a'));
  });

  test('different seeds name different ids', () {
    expect(fixtureEntryId('a'), isNot(fixtureEntryId('b')));
    expect(fixtureTurnId('a'), isNot(fixtureTurnId('b')));
  });

  test('a fixture turn gives the fixture entry of the same seed', () {
    expect(fixtureTurnId('a').entry, fixtureEntryId('a'));
  });

  test('a seed outside ASCII is hashed whole, not by its low bytes', () {
    // U+0161 and U+0261 share their low byte, 0x61.
    expect(fixtureEntryId('š'), isNot(fixtureEntryId('ɡ')));
  });

  test('a fixture id reads back from its hex', () {
    final id = fixtureEntryId('a');
    expect(EntryId.parse(id.hex), id);
  });
}
