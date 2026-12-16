# json_decoder_test

Run your real `fromJson` decoder against deliberate changes to a known-good
JSON fixture. Each case reports the field path and change in its test name.

Requires Dart 3.6.2 or later in the 3.x series. Flutter 3.27.4 includes Dart
3.6.2.

## Installation

Add the package as a dev dependency with `dart pub add --dev json_decoder_test`
or `flutter pub add --dev json_decoder_test`. To try an unpublished checkout,
use a path dependency pointing to the checkout.

Declare `test` as a dev dependency in Dart projects that import it directly.
In Flutter projects, declare `flutter_test` as a dev dependency from the Flutter SDK.

## Usage

Import `package:json_decoder_test/json_decoder_test.dart` and either
`package:test/test.dart` (Dart) or
`package:flutter_test/flutter_test.dart` (Flutter). Register cases in
`main()` or inside a test group.

```dart
testJsonDecoder(
  'User.fromJson',
  fixture: {'id': 42, 'status': 'active'},
  decode: User.fromJson,
  cases: [
    ...DecoderCase.rejectsMissingOrNull(['id'], isA<TypeError>()),
    DecoderCase.rejects(JsonMutation.replace(['id'], '42'), isA<TypeError>()),
    DecoderCase.decodes(
      JsonMutation.replace(['status'], 'paused'),
      isA<User>().having((user) => user.status, 'status', Status.unknown),
    ),
  ],
);
```

Pass string keys and zero-based array indices to address nested values, for
example `['orders', 0, 'status']`. For a single mutation, remove and replace
targets must exist in the original fixture. In a sequence, targets are checked
after the preceding steps.
An invalid target fails the case before the decoder runs. Fixtures and
replacement values must be JSON-encodable.
Each case gets its own copy, so mutations and decoder writes do not leak
between tests. The original fixture also gets a baseline test. The decoder
can return a value or a future. Supply an exception matcher for a rejection,
or an expected value or matcher for a successful decode.

### Test a root JSON array

Use `testJsonArrayDecoder` when the API returns a list directly.

```dart
testJsonArrayDecoder(
  'decodeUsers',
  fixture: [{'id': 1}, {'id': 2}],
  decode: (items) => items
      .map((item) => User.fromJson(item as Map<String, dynamic>))
      .toList(),
  baseline: hasLength(2),
  cases: [
    DecoderCase.decodes(JsonMutation.remove([0]), hasLength(1)),
    DecoderCase.rejects(
      JsonMutation.replace([1, 'id'], 'invalid'),
      isA<TypeError>(),
    ),
  ],
);
```

Use `[0]` for the first element and `[0, 'id']` for a field in that element.
Sequence steps work on the current array, so removing an element shifts later
indices. `JsonMutation.add` adds keys to objects, including objects inside the
array. Every case receives its own copy of the original list. The decoder may
return a value or a future, and an empty array is a valid fixture.

### Run a root array decoder against named fixtures

Use `testJsonArrayDecoderFixtures` with `DecoderArrayFixture` to check empty,
single-item and invalid responses with the same decoder:

```dart
testJsonArrayDecoderFixtures(
    'decodeUsers across API payloads',
    decode: (items) => items
        .map((item) => User.fromJson(item as Map<String, dynamic>))
        .toList(),
    fixtures: [
      DecoderArrayFixture('empty response', json: [], expected: isEmpty),
      DecoderArrayFixture(
        'one user',
        json: [{'id': 1}],
        expected: hasLength(1),
        cases: [
          DecoderCase.rejects(
            JsonMutation.remove([0, 'id']), isA<TypeError>(),
          ),
        ],
      ),
      DecoderArrayFixture.rejects(
        'invalid user id',
        json: [{'id': 'invalid'}],
        error: isA<TypeError>(),
      ),
    ],
  );
```

Each successful fixture registers a baseline and its own mutation cases.
`DecoderArrayFixture.rejects` registers one rejection test without mutations.
Both synchronous exceptions and failed futures must match the supplied matcher;
unexpected success or a mismatched error fails the test.

Arrays are snapshotted when tests are registered and copied for every test,
including nested objects. Mutations and decoder writes cannot change another
case or fixture. Paths and sequences follow the same rules as
`testJsonArrayDecoder`; invalid paths fail before the decoder runs.
Test names include the decoder description, fixture name and case description.

### Test newly added server fields

Use `JsonMutation.add` to check how a decoder handles an object key absent from
the original fixture:

```dart
DecoderCase.decodes(
  JsonMutation.add(['server_metadata'], {'revision': 2}),
  isA<User>().having((user) => user.id, 'id', 42),
)
```

For a strict decoder that rejects unknown fields, use
`DecoderCase.rejects(JsonMutation.add(['extra'], true), yourErrorMatcher)`.
The library checks the outcome you specify; it does not require decoders to
ignore extra fields.

Parent containers must already exist. A path such as
`['orders', 0, 'metadata']` can add a key to an object inside an array. Adding
an existing key (including one whose value is null), creating missing parents,
or inserting/appending array elements fails before the decoder is called.
Use `JsonMutation.replace` to change an existing value.

Added values must be JSON-encodable, including null, and are snapshotted when
constructing the mutation. Each case receives a fresh copy of the added value
and fixture, for both synchronous and asynchronous decoders. Test names include
the operation and path, such as `add $.server_metadata`.

### Insert an array element

Use `JsonMutation.insert` to grow an array without overwriting its existing
items. With the root array fixture `[{'id': 1}, {'id': 2}]`:

```dart
DecoderCase.decodes(
  JsonMutation.insert([1], {'id': 3}),
  hasLength(3),
)

DecoderCase.rejects(
  JsonMutation.insert([2], {'id': 'invalid'}),
  isA<TypeError>(),
)
```

The first case inserts before index 1; the second appends an invalid element
and expects the decoder to reject it. Use `['items', 0]` for a nested array.
The parent array must already exist. Index zero inserts at the beginning,
index equal to the current length appends, and index zero works for an empty
array. Larger indices, missing parents, non-array parents and non-integer final
segments fail before decoding. Empty paths, negative indices and invalid path
segment types are rejected when the mutation is constructed.

Inserted values must be JSON-encodable, including null. Paths and values are
snapshotted at construction, and every case gets independent copies, including
when using asynchronous decoders or reusing a mutation across named fixtures.
`insert` works with both object and root array test APIs. `add` continues to
add object keys only; it does not insert array elements.

In a sequence, insertion uses the array after preceding steps. Existing items
at and after the insertion index shift right; later steps use those new indices.
For example, insert `[0]` and then replace `[0, 'id']` to modify the inserted
object. An invalid insertion in a sequence reports its one-based step and path
before the decoder runs. Test names include the insertion operation and path.

### Apply several changes in one case

Use `JsonMutation.sequence` when a scenario changes multiple fields, such as
switching a customer type and supplying the fields required by that type.
The existing `DecoderCase.decodes` and `DecoderCase.rejects` constructors both
accept a sequence. For the `User` model in the runnable example:

```dart
DecoderCase.decodes(
  JsonMutation.sequence([
    JsonMutation.replace(['id'], 7),
    JsonMutation.replace(['status'], 'paused'),
  ]),
  isA<User>()
      .having((user) => user.id, 'id', 7)
      .having((user) => user.status, 'status', Status.unknown),
)
```

Steps run from top to bottom on one fresh copy of the original fixture. The
decoder runs once after all steps succeed. A step can use a parent added by a
preceding step. Array indices refer to the current array: after removing index
`0`, replacing index `0` changes the element that moved into the first position.

A sequence must not be empty. Its input iterable is copied at construction;
mutation paths and added/replacement values retain their existing snapshots.
Nested sequences contribute their steps in order. Each test gets independent
fixture and value copies, including for asynchronous decoders.

An invalid step fails the case before the decoder runs, even if the expected
error matcher would accept `StateError`. The error includes its one-based step
number in the expanded sequence and the invalid JSON path. Earlier changes are
discarded with that test's fixture copy; other cases and the original input are
unaffected. Test names list the operations in execution order.

`JsonMutation.sequence(...).path` is an immutable empty list representing the
fixture root, rather than any individual step's target. The `remove`, `replace`
and `add` constructors still reject empty paths and keep their behavior.

### Test required fields and enum fallbacks

For a required field, test missing keys, explicit `null`, and values of the
wrong type as separate cases. `DecoderCase.rejectsMissingOrNull` creates the
first two cases. Pass `nullError:` when the decoder reports explicit null
with a different exception. For an optional enum, use a known value in the
baseline and test an unrecognized value and explicit `null` separately. For
example, a mission source decoder might map an unrecognized source code to
`SourceType.unknown` and preserve `null` when the API sends no source type.
Use a matcher that checks the decoded field to verify both outcomes.

### Run the same decoder against named fixtures

```dart
testJsonDecoderFixtures(
  'User.fromJson across API payloads',
  decode: User.fromJson,
  fixtures: [
    DecoderFixture(
      'current payload',
      json: {'id': 42, 'status': 'active'},
      expected: isA<User>().having((user) => user.status, 'status', Status.active),
    ),
    DecoderFixture(
      'unrecognized status',
      json: {'id': 42, 'status': 'paused'},
      expected: isA<User>().having((user) => user.status, 'status', Status.unknown),
    ),
  ],
);
```

For fixtures created with `DecoderFixture`, the original payload must decode
successfully. The optional `expected`
matcher checks its decoded result, and `cases` adds mutations specific to that
fixture. Test names include the decoder description and fixture name.

Use `DecoderFixture.rejects` for an original payload that must fail:

```dart
DecoderFixture.rejects(
  'missing required id',
  json: {'status': 'active'},
  error: isA<TypeError>(),
)
```

This constructor registers one test and accepts an error matcher. Both
synchronous exceptions and failed futures are checked. A successful decode
or an error that does not match makes the test fail. Rejected fixtures have
no mutation cases. Existing fixtures and mutation APIs keep their behavior
when upgrading from 0.3.0.

The [complete example](example/json_decoder_test_example.dart) includes the
`User` model, imports, and test entry point. From this checkout, run it with
`dart test example/json_decoder_test_example.dart`.
