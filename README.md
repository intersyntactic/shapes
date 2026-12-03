# is_shapes

What an intersyntactic shape file uses to mark the fields a node is about, and
to name a node, point at it exactly or by what it is about, say who wrote it,
and take it back.

A shape is a Dart type, and binding an offering to an acceptor is the analyzer
checking that one type can be assigned to the other
([#1069](https://github.com/enspyrco/intersyntactic/issues/1069)). Dart
matches classes by name, so two modules that each declared a `TurnId` would
have two types, neither of which can be passed for the other. These are
declared once, here, for every module that needs them.

```dart
import 'package:is_shapes/is_shapes.dart';

/// A note is about when it was written; its text is its value, and may be
/// edited; its author may take it back.
final class Note implements Withdrawable {
  const Note({required this.sentAt, required this.text});
  @identity
  final DateTime sentAt;
  final String text;
}

final takeBack = Withdrawal<Note>(target: sent, by: author);
```

## Anchor, version, exact id

A node can be named three ways, each answering one question:

| Question | Name | Hashed from |
|---|---|---|
| What is it about? | its **anchor**, `SemanticAnchor` | shape + identity fields |
| What does it say? | its **version** (no type yet, [#12](https://github.com/intersyntactic/shapes/issues/12)) | shape + all fields |
| Which one, exactly? | its **exact id**, `TurnId` | parent + bytes |

A node is never changed. A new node at an anchor that already has one is a
new exact id, whatever made it: a message edited, a forecast reissued, a
report run again. It's a new version only if it says something different.
Every annotation rule compares two of these. An approval holds for a later
node at its anchor with the same version, the way a GitHub review comment
stays put when a push doesn't touch its line. A correction is held when the
node now at its anchor is another version than the one seen. Who saw what
is the exact id alone.

The "identity version" an anchor is hashed with (RULINGS) is something
else: a number on the shape, changed when the shape changes which fields are
identity.

## What is here

- `@identity`: marks a field as what the node is about. Every other field is
  its value, what it says, which a later node at the same anchor may say
  differently. A shape with no field marked has
  every field as identity, so revision is opt-in
  ([#1068](https://github.com/enspyrco/intersyntactic/issues/1068)). The
  analyzer reads it from source by its type, `Identity`, without running
  anything.
- `Value`: the other half of a shape. A shape that can be corrected gathers
  its value into one class extending `Value`, under whatever name fits it
  (Hart's `RungVerdict extends Value`), and `NodeCorrection<V extends Value>` in
  `is_annotation_shapes` proposes a new one. It is `abstract base`: another
  library can extend it but not implement it, and a record or an extension
  type can't be one. Declare values `final`.
- `TurnId`: one exact node: the sha256 of its parent's id and its own bytes,
  like a git commit.
- `SemanticAnchor`: what a node is about, hashed from its shape and identity
  fields only, so later nodes about the same thing share it.
- `Target`: the two together, so a reference finds a later node at the same
  anchor, and a reader can tell when two nodes have come to share one.
- `ActorId`: who wrote a node, a person or an agent, prefixed by the source
  that minted it: `slack:T0001/U024BE7LH`, or `agent:<id>`, an opaque id the
  agent's install mints on first boot. An agent's name can change; its id
  never does.
- `PersonName` and `PersonAccounts`, the people list: a person by the name a
  rules file gives them (`hart`), and every actor id that is theirs, so rules
  name one person whether they write from Slack or Teams. An account is under
  at most one person and every person has one; a list that breaks either
  can't be built, and `fromJson` names the part at fault. `personOf` finds
  whose an account is. It sits beside the ids and changes none already
  written.
- `MissionId`: a mission, one span of work under one set of rules, admitted
  from outside or started in the app, which ends. Named by the logbook's id
  for the entry that started it, `MissionId.startedBy(entryId)`, so whoever
  starts a mission names it.
- `EntryId`: any entry recorded in the logbook (a turn, an event, an
  airlock decision, a reply chunk), the same digest as the logbook's own id
  for it. Take it from what the logbook hands back: `is_logbook_client`
  (0.5.0 and later) gives one as `entry.entryId`, `written.entryId` and the
  like. A `TurnId` gives
  its own as `turn.entry`; there's no way back, since whether an entry is a
  turn is the record's to say.
- `DecidedBy`: who made a decision a record holds, `rules` (without asking
  the person) or `person`. Records write these names, so they never change.
- `RuleName`: a row of a rules table, by the name written on it, unique in
  its file (`hart-opus-anywhere`). A decision records the row that allowed
  it, so "why was this allowed?" leads back to a line someone wrote.
- `TrajectoryId`: a trajectory, one line of turns in a mission, the
  person's and the agent's alike, named the same way by the entry that
  started it. It names the line, not who is on it. A trajectory is only ever
  started: one launched from a point on another names its parent in its own
  first entry.
- `Withdrawable`: a shape whose nodes can be taken back says so by
  implementing it. A withdrawal is final: changing your mind back is a new
  node, with a new id, which no earlier withdrawal targets.
- `Withdrawal<T extends Withdrawable>`: takes back a `T`, the exact node its
  author wrote. Readers
  apply one rule everywhere: an `X` counts while no later `Withdrawal<X>` from
  its author targets it. `T` routes the withdrawal to the acceptors waiting
  on it; no field holds a `T`, so the reader that fetches the target checks
  it is one.

Every id is a class with a library-private constructor, made by `parse`,
which returns null for a malformed one, or, where the bytes it names are the
caller's own to hash, by `of`
([enspyrco/intersyntactic#1082](https://github.com/enspyrco/intersyntactic/pull/1082)).
Code that holds one never asks whether it is well formed. No id named by a
logbook entry has an `of`: `EntryId` and `TurnId` are read from the logbook's
id, and `MissionId` and `TrajectoryId` are made from that `EntryId` by
`startedBy`. The logbook hashes the bytes it stores, and every other reader
takes the id it gives back, so no two programs hash an entry and disagree.
Tests build an entry's id from a seed with `package:is_shapes/testing.dart`
(`fixtureEntryId`, `fixtureTurnId`). They are classes, not
extension types, because a `String` can be cast to an extension type and skip
the check. `TurnId` and `SemanticAnchor` are `Sha256Name`s from
[`is_content_id`](https://github.com/intersyntactic/content_id), made with its
`sha256`, so every name in intersyntactic is made by one sha256 that can be
checked in one place. Two kinds of name with the same bytes are never equal.

The annotation shapes, a comment, a correction and an approval, are built on
these in [`is_annotation_shapes`](https://github.com/intersyntactic/annotation_shapes).
An annotation is a node an actor writes beside another node: it points at that
node and never changes it, as in the
[W3C Web Annotation model](https://www.w3.org/TR/annotation-model/).

## Still open

- **How a node becomes bytes.** `SemanticAnchor.of` hashes the bytes it is
  given. Which bytes those are (a shape and its identity fields, encoded) is
  the shape language's to say, so there is no `toJson` here yet
  ([enspyrco/intersyntactic#1118](https://github.com/enspyrco/intersyntactic/issues/1118)).

## The pure list

A shape file may import only what import admission's pure list allows
([#1046](https://github.com/enspyrco/intersyntactic/issues/1046)). This
package imports only `is_content_id`, which imports only `dart:typed_data`,
and `checked_json`; they have to be on that list.
`test/pure_list_test.dart` holds it to the list, and it reads every branch of
a conditional import, not only the first.

## Depending on it

```yaml
dependencies:
  is_shapes: ^0.6.1
```

It is published after `is_content_id`, and before `is_annotation_shapes`, since
each depends on the one before.
