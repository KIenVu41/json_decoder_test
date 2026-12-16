import 'package:json_decoder_test/json_decoder_test.dart';
import 'package:test/test.dart';

void main() {
  var calls = 0;
  testJsonDecoder(
    'invalid insert object',
    fixture: {
      'items': [1],
      'scalar': 1,
      'nothing': null
    },
    decode: (json) {
      calls++;
      return json;
    },
    cases: [
      for (final path in <List<Object>>[
        ['items'],
        ['new'],
        ['missing', 0],
        ['nothing', 0],
        ['scalar', 0],
        ['items', '0'],
        ['items', 2],
        ['items', 1, 0],
      ])
        DecoderCase.rejects(JsonMutation.insert(path, 2), isA<StateError>()),
      DecoderCase.rejects(
          JsonMutation.sequence([
            JsonMutation.insert(['items', 0], 2),
            JsonMutation.insert(['items', 3], 3),
          ]),
          isA<StateError>()),
    ],
  );
  testJsonArrayDecoder(
    'invalid insert root',
    fixture: [1],
    decode: (items) {
      calls++;
      return items;
    },
    cases: [
      DecoderCase.rejects(JsonMutation.insert([2], 2), isA<StateError>()),
      DecoderCase.rejects(JsonMutation.insert(['0'], 2), isA<StateError>()),
    ],
  );
  tearDownAll(() => expect(calls, 2));
}
