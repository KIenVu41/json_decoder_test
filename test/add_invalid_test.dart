@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('invalid additions fail before the decoder and its error matcher',
      () async {
    final events = await _runFailingFixture('test/fixtures/invalid_add.dart');
    final errors = events.where((event) => event['type'] == 'error').toList();
    expect(errors, hasLength(10));
    for (final error in errors) {
      expect(error['error'], contains('Invalid JSON fixture path:'));
    }
    expect(
        events.where((event) =>
            event['type'] == 'testDone' && event['result'] != 'success'),
        hasLength(10));
  });

  test('invalid sequences fail at the step before the decoder runs', () async {
    final events =
        await _runFailingFixture('test/fixtures/invalid_sequence.dart');
    final errors = events.where((event) => event['type'] == 'error').toList();
    expect(errors, hasLength(5));
    for (final error in errors) {
      expect(
          error['error'], contains('Invalid JSON mutation sequence at step'));
      expect(error['error'], contains('Invalid JSON fixture path:'));
    }
    final messages = errors.map((event) => event['error'] as String);
    expect(messages,
        contains(contains('step 1: Invalid JSON fixture path: \$.missing')));
    expect(messages,
        contains(contains('step 3: Invalid JSON fixture path: \$.missing')));
    expect(messages,
        contains(contains('step 2: Invalid JSON fixture path: \$.items[0]')));
    expect(
        events.where((event) =>
            event['type'] == 'testDone' && event['result'] != 'success'),
        hasLength(5));
    final names = events
        .where((event) => event['type'] == 'testStart')
        .map((event) => (event['test'] as Map)['name']);
    expect(
        names, contains(contains('sequence (remove \$.id; set \$.id to 2)')));
  });

  test('named arrays enforce expectations and validate before decoding',
      () async {
    final events =
        await _runFailingFixture('test/fixtures/invalid_array_fixtures.dart');
    final errors = events.where((event) => event['type'] == 'error').toList();
    expect(errors, hasLength(7));
    expect(
        errors.where((event) => (event['error'] as String)
            .contains(r'Invalid JSON fixture path: $[1]')),
        hasLength(1));
    final names = events
        .where((event) => event['type'] == 'testStart')
        .map((event) => (event['test'] as Map)['name']);
    expect(names,
        contains('named bounds invalid mutation rejects when we remove \$[1]'));
    expect(
        names,
        contains(
            'wrong expectations async=true unexpected success rejects the original fixture'));
  });

  test('invalid insert targets fail before the decoder and its matcher',
      () async {
    final events =
        await _runFailingFixture('test/fixtures/invalid_insert.dart');
    final errors = events.where((event) => event['type'] == 'error').toList();
    expect(errors, hasLength(11));
    for (final error in errors) {
      expect(error['error'], contains('Invalid JSON fixture path:'));
    }
    expect(errors.map((e) => e['error']),
        contains(contains(r'step 2: Invalid JSON fixture path: $.items[3]')));
    final names = events
        .where((event) => event['type'] == 'testStart')
        .map((event) => (event['test'] as Map)['name']);
    expect(names,
        contains(r'invalid insert root rejects when we insert $[2] with 2'));
    expect(
        events.where((event) =>
            event['type'] == 'testDone' && event['result'] != 'success'),
        hasLength(11));
  });

  test('root array bounds fail before the decoder runs', () async {
    final events = await _runFailingFixture('test/fixtures/invalid_array.dart');
    final errors = events.where((event) => event['type'] == 'error');
    expect(errors, hasLength(1));
    expect(
        errors.single['error'], contains(r'Invalid JSON fixture path: $[1]'));
  });
}

Future<List<Map<String, dynamic>>> _runFailingFixture(String path) async {
  final result = await Process.run(Platform.resolvedExecutable, [
    'test',
    path,
    '--reporter=json',
  ]);
  expect(result.exitCode, 1, reason: '${result.stdout}\n${result.stderr}');
  return const LineSplitter()
      .convert(result.stdout as String)
      .where((line) => line.startsWith('{'))
      .map((line) => jsonDecode(line) as Map<String, dynamic>)
      .toList();
}
