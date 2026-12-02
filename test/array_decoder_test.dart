import 'package:json_decoder_test/json_decoder_test.dart';
import 'package:test/test.dart';

void main() {
  final fixture = [
    {'id': 1},
    {'id': 2},
  ];
  testJsonArrayDecoder(
    'async root array decoder',
    fixture: fixture,
    decode: (items) async {
      final ids = items.map((item) => (item as Map)['id'] as int).toList();
      items.clear();
      return ids;
    },
    baseline: equals([1, 2]),
    cases: [
      DecoderCase.decodes(
        JsonMutation.sequence([
          JsonMutation.remove([0]),
          JsonMutation.replace([0, 'id'], 3),
          JsonMutation.add([0, 'metadata'], true),
        ]),
        [3],
      ),
      DecoderCase.decodes(JsonMutation.replace([0, 'id'], 4), [4, 2]),
      DecoderCase.rejects(JsonMutation.replace([1], null), isA<TypeError>()),
    ],
  );
  fixture.first['id'] = 99;
  fixture.clear();

  testJsonArrayDecoder(
    'empty root array',
    fixture: [],
    decode: (items) => items,
    baseline: isEmpty,
    cases: [],
  );
}
