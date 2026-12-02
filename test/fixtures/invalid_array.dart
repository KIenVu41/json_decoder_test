import 'package:json_decoder_test/json_decoder_test.dart';
import 'package:test/test.dart';

void main() {
  var calls = 0;
  testJsonArrayDecoder(
    'root array bounds',
    fixture: [1],
    decode: (items) {
      calls++;
      return items.single;
    },
    baseline: equals(1),
    cases: [
      DecoderCase.rejects(JsonMutation.remove([1]), isA<StateError>()),
    ],
  );
  tearDownAll(() => expect(calls, 1));
}
