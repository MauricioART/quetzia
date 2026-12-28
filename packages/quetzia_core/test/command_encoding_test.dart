import 'dart:convert';

import 'package:quetzia_core/quetzia_core.dart';
import 'package:test/test.dart';

void main() {
  test('command v1 canonical UTF-8 vector', () {
    expect(
      utf8.decode(
        commandBytes(
          type: 'draft.save',
          version: 1,
          target: '00000000-0000-4000-8000-000000000001',
          expectedRevision: null,
          body: {'payload_ref': 'ref-a'},
        ).expand((chunk) => chunk).toList(),
      ),
      '{"body":{"payload_ref":"ref-a"},"expected_revision":null,"target":"00000000-0000-4000-8000-000000000001","type":"draft.save","version":1}',
    );
  });
  test('recursive order, list semantics, UTC and opaque Unicode', () {
    List<int> bytes(Object data) => commandBytes(
      type: 'test',
      version: 1,
      target: 't',
      expectedRevision: 'r',
      body: {'data': data},
    ).expand((chunk) => chunk).toList();
    expect(
      bytes([
        {'b': 'ñ', 'a': 1},
        2,
      ]),
      bytes([
        {'a': 1, 'b': 'ñ'},
        2,
      ]),
    );
    expect(bytes([1, 2]), isNot(bytes([2, 1])));
    expect(
      bytes(DateTime.parse('2026-01-01T01:00:00+01:00')),
      bytes('2026-01-01T00:00:00.000000Z'),
    );
    expect(bytes([1, 2].map((n) => n)), bytes([1, 2]));
    expect(() => bytes({1, 2}), throwsFormatException);
    expect(() => bytes(double.nan), throwsFormatException);
  });
}
