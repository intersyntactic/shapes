/// Ids for tests to build fixtures with, kept out of `is_shapes.dart` so
/// code outside a test has to import this library on purpose to reach them.
///
/// Outside a test, an entry's id comes from the logbook, which hashes the
/// bytes it stores; nothing else hashes bytes into an [EntryId] or a
/// [TurnId]. A test has no logbook, so it names a made-up entry by a seed.
///
/// A seed names one digest across both kinds: `fixtureTurnId(s).entry` is
/// `fixtureEntryId(s)`, as a recorded turn's entry is.
library;

import 'dart:convert';

import 'package:is_content_id/is_content_id.dart';

import 'is_shapes.dart';

/// A made-up entry's id, the same for the same [seed].
EntryId fixtureEntryId(String seed) => EntryId.parse(_digestHex(seed))!;

/// A made-up turn's id, the same for the same [seed].
TurnId fixtureTurnId(String seed) => TurnId.parse(_digestHex(seed))!;

/// The sha256 of [seed] in UTF-8, as lower-case hex: always a well-formed
/// id, so the `!`s above never throw.
String _digestHex(String seed) => ObjectId.of(utf8.encode(seed)).hex;
