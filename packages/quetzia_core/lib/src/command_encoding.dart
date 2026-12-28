import 'dart:convert';

/// Produces chunks so a batch never needs a second contiguous JSON buffer.
/// Owners supply normalized domain decimals and sort any set fields by ID.
/// Lists (including duplicate items) retain their exact order.
Iterable<List<int>> commandBytes({
  required String type,
  required int version,
  required String target,
  required String? expectedRevision,
  required Map<String, Object?> body,
}) => _encode({
  'type': type,
  'version': version,
  'target': target,
  'expected_revision': expectedRevision,
  'body': body,
});

Iterable<List<int>> _encode(Object? value) sync* {
  if (value is Map<String, Object?>) {
    yield const [123]; // {
    var first = true;
    for (final key in value.keys.toList()..sort()) {
      if (!first) yield const [44];
      first = false;
      yield utf8.encode(jsonEncode(key));
      yield const [58];
      yield* _encode(value[key]);
    }
    yield const [125];
  } else if (value is Iterable && value is! Set) {
    // Lazily encode ordered batches, retaining only the current record.
    yield const [91];
    var first = true;
    for (final element in value) {
      if (!first) yield const [44];
      first = false;
      yield* _encode(element);
    }
    yield const [93];
  } else if (value is DateTime) {
    final iso = value.toUtc().toIso8601String();
    yield utf8.encode(
      jsonEncode(value.microsecond == 0 ? iso.replaceFirst('Z', '000Z') : iso),
    );
  } else if (value == null ||
      value is String ||
      value is bool ||
      value is int) {
    yield utf8.encode(jsonEncode(value));
  } else {
    throw const FormatException('Expected normalized command value');
  }
}
