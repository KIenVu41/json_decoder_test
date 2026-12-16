import 'dart:convert';

import 'package:json_decoder_test/json_decoder_test.dart';
import 'package:test/test.dart';

void main() {
  for (final asynchronous in [false, true]) {
    List<dynamic> decode(List<dynamic> items) => items;
    testJsonArrayDecoder(
      'insert positions async=$asynchronous',
      fixture: [1, 3],
      decode: asynchronous ? (items) async => decode(items) : decode,
      baseline: equals([1, 3]),
      cases: [
        DecoderCase.decodes(JsonMutation.insert([0], 0), [0, 1, 3]),
        DecoderCase.decodes(JsonMutation.insert([1], 2), [1, 2, 3]),
        DecoderCase.decodes(JsonMutation.insert([2], 4), [1, 3, 4]),
        DecoderCase.decodes(JsonMutation.insert([1], null), [1, null, 3]),
      ],
    );

    testJsonArrayDecoderFixtures(
      'empty array async=$asynchronous',
      decode: asynchronous ? (items) async => decode(items) : decode,
      fixtures: [
        DecoderArrayFixture(
          'insert first item',
          json: [],
          expected: isEmpty,
          cases: [
            for (final value in <Object?>[
              null,
              true,
              'text',
              1,
              2.5,
              [1],
              {'id': 1}
            ])
              DecoderCase.decodes(JsonMutation.insert([0], value), [value]),
            DecoderCase.decodes(
              JsonMutation.sequence([
                JsonMutation.insert([0], <String, dynamic>{}),
                JsonMutation.add([0, 'id'], 1),
                JsonMutation.sequence([
                  JsonMutation.insert([0], {'id': 2}),
                  JsonMutation.remove([1]),
                ]),
                JsonMutation.replace([0, 'id'], 3),
              ]),
              [
                {'id': 3}
              ],
            ),
          ],
        ),
      ],
    );

    final path = <Object>[0];
    final value = <String, dynamic>{
      'flags': [true]
    };
    final insert = JsonMutation.insert(path, value);
    final fixture = <dynamic>[
      {'id': 1}
    ];
    List<dynamic> destructiveDecode(List<dynamic> items) {
      final snapshot = jsonDecode(jsonEncode(items)) as List<dynamic>;
      for (final item in items.cast<Map<String, dynamic>>()) {
        (item['flags'] as List<dynamic>?)?.clear();
        item.clear();
      }
      items.clear();
      return snapshot;
    }

    testJsonArrayDecoderFixtures(
      'insert snapshots async=$asynchronous',
      decode: asynchronous
          ? (items) async => destructiveDecode(items)
          : destructiveDecode,
      fixtures: [
        for (var repeat = 0; repeat < 2; repeat++)
          DecoderArrayFixture(
            'shared fixture $repeat',
            json: fixture,
            expected: equals([
              {'id': 1}
            ]),
            cases: [
              for (var i = 0; i < 2; i++)
                DecoderCase.decodes(insert, [
                  {
                    'flags': [true]
                  },
                  {'id': 1}
                ]),
            ],
          ),
      ],
    );
    path[0] = 99;
    (value['flags'] as List).clear();
    value.clear();
    (fixture.first as Map)['id'] = 99;
    fixture.clear();

    List<int> strictDecode(List<dynamic> items) =>
        items.map((item) => (item as Map)['id'] as int).toList();
    testJsonArrayDecoder(
      'reject inserted invalid row async=$asynchronous',
      fixture: [
        {'id': 1}
      ],
      decode:
          asynchronous ? (items) async => strictDecode(items) : strictDecode,
      baseline: equals([1]),
      cases: [
        DecoderCase.rejects(
            JsonMutation.insert([1], {'id': 'invalid'}), isA<TypeError>())
      ],
    );
  }

  testJsonDecoderFixtures(
    'nested insert',
    decode: (json) => json,
    fixtures: [
      DecoderFixture('array in object', json: {
        'items': [1, 3]
      }, cases: [
        DecoderCase.decodes(JsonMutation.insert(['items', 1], 2), {
          'items': [1, 2, 3]
        }),
        DecoderCase.decodes(
            JsonMutation.sequence([
              JsonMutation.remove(['items', 0]),
              JsonMutation.insert(['items', 1], 4),
            ]),
            {
              'items': [3, 4]
            }),
      ]),
      DecoderFixture('array in array', json: {
        'items': [
          [1],
          [3]
        ]
      }, cases: [
        DecoderCase.decodes(JsonMutation.insert(['items', 0, 1], 2), {
          'items': [
            [1, 2],
            [3]
          ]
        }),
      ]),
      DecoderFixture('literal escaped key', json: {
        'a.b["c"]': []
      }, cases: [
        DecoderCase.decodes(JsonMutation.insert(['a.b["c"]', 0], null), {
          'a.b["c"]': [null]
        }),
      ]),
    ],
  );

  test('insert validates paths and JSON values at construction', () {
    expect(() => JsonMutation.insert([], null), throwsArgumentError);
    expect(() => JsonMutation.insert([-1], null), throwsArgumentError);
    expect(() => JsonMutation.insert([true], null), throwsArgumentError);
    expect(() => JsonMutation.insert([0], Object()),
        throwsA(isA<JsonUnsupportedObjectError>()));
    final cyclic = <dynamic>[];
    cyclic.add(cyclic);
    expect(() => JsonMutation.insert([0], cyclic),
        throwsA(isA<JsonCyclicError>()));
    expect(() => JsonMutation.insert([0], double.nan),
        throwsA(isA<JsonUnsupportedObjectError>()));
    final mutation = JsonMutation.insert([0], 1);
    expect(() => mutation.path.add(1), throwsUnsupportedError);
  });
}
