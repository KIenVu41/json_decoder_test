import 'package:json_decoder_test/json_decoder_test.dart';
import 'package:test/test.dart';

void main() {
  for (final asynchronous in [false, true]) {
    final valid = <dynamic>[
      {'id': 1},
      {'id': 2}
    ];
    final invalid = <dynamic>[
      <String, dynamic>{'id': 'invalid'}
    ];
    List<int> decode(List<dynamic> items) {
      final ids =
          items.map((item) => (item as Map).remove('id') as int).toList();
      items.clear();
      return ids;
    }

    testJsonArrayDecoderFixtures<List<int>>(
      'named arrays async=$asynchronous',
      decode: asynchronous ? (items) async => decode(items) : decode,
      fixtures: [
        DecoderArrayFixture('empty', json: [], expected: isEmpty),
        DecoderArrayFixture(
          'users',
          json: valid,
          expected: equals([1, 2]),
          cases: [
            DecoderCase.decodes(
              JsonMutation.sequence([
                JsonMutation.remove([0]),
                JsonMutation.replace([0, 'id'], 3),
                JsonMutation.add([0, 'metadata'], true),
              ]),
              [3],
            ),
            DecoderCase.rejects(
              JsonMutation.remove([0, 'id']),
              isA<TypeError>(),
            ),
          ],
        ),
        DecoderArrayFixture('shared users',
            json: valid, expected: equals([1, 2])),
        DecoderArrayFixture.rejects(
          'invalid id',
          json: invalid,
          error: isA<TypeError>(),
        ),
        DecoderArrayFixture.rejects(
          'shared invalid id',
          json: invalid,
          error: isA<TypeError>(),
        ),
      ],
    );
    (valid.first as Map)['id'] = 99;
    valid.clear();
    (invalid.first as Map)['id'] = 1;
    invalid.clear();
  }
}
