import 'package:json_decoder_test/json_decoder_test.dart';
import 'package:test/test.dart';

void main() {
  var calls = 0;
  testJsonArrayDecoderFixtures(
    'named bounds',
    decode: (items) {
      calls++;
      return items.single;
    },
    fixtures: [
      DecoderArrayFixture('invalid mutation', json: [
        1
      ], cases: [
        DecoderCase.rejects(JsonMutation.remove([1]), isA<StateError>()),
      ]),
    ],
  );
  tearDownAll(() => expect(calls, 1));
  for (final asynchronous in [false, true]) {
    testJsonArrayDecoderFixtures(
      'wrong expectations async=$asynchronous',
      decode: asynchronous
          ? (items) async => items.single as int
          : (items) => items.single as int,
      fixtures: [
        DecoderArrayFixture('wrong baseline', json: [1], expected: equals(2)),
        DecoderArrayFixture.rejects('unexpected success',
            json: [1], error: isA<TypeError>()),
        DecoderArrayFixture.rejects('wrong error',
            json: ['bad'], error: isA<FormatException>()),
      ],
    );
  }
}
