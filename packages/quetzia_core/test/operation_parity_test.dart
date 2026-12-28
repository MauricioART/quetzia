import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:test/test.dart';

const lowerId = '78d7f8be-f709-43da-84af-000000000004';
const equalId = '78d7f8be-f709-43da-84af-000000000003';
const earlierSequenceId = '78d7f8be-f709-43da-84af-000000000008';
const olderId = '78d7f8be-f709-43da-84af-000000000009';

typedef _Decision = ({String id, bool passes});

final class _Observation {
  _Observation(String id, this.originalTime, this.sequence, this.numerator)
    : id = EntityId<_Observation>(id);

  final EntityId<_Observation> id;
  final DateTime originalTime;
  final int sequence;
  final BigInt numerator;
}

bool _passes(BigInt numerator, BigInt denominator, BigInt threshold) {
  return switch (ExactThreshold.meets(
    scaledNumerator: numerator,
    denominator: denominator,
    scaledThreshold: threshold,
  )) {
    Ok(:final value) => value,
    Err(:final code) => fail('Unexpected threshold error: ${code.value}'),
  };
}

// The fixture models the original order key without implementing a domain owner.
int _byOriginalOrder(_Observation left, _Observation right) {
  final byTime = right.originalTime.compareTo(left.originalTime);
  if (byTime != 0) return byTime;
  final bySequence = right.sequence.compareTo(left.sequence);
  if (bySequence != 0) return bySequence;
  return right.id.value.compareTo(left.id.value);
}

Page<_Decision> _decisionPage(
  Iterable<_Observation> input,
  BigInt denominator,
  BigInt threshold,
) {
  final ordered = input.toList()..sort(_byOriginalOrder);
  return Page(
    items: ordered.map(
      (observation) => (
        id: observation.id.value,
        passes: _passes(observation.numerator, denominator, threshold),
      ),
    ),
    truncated: false,
  );
}

void main() {
  final threshold = BigInt.from(800000);
  final denominator = BigInt.parse('9007199254740993');
  final boundary = threshold * denominator;

  test('operation parity: adjacent exact threshold decisions', () {
    final numerators = [boundary - BigInt.one, boundary, boundary + BigInt.one];
    final observed = numerators.map(
      (numerator) => _passes(numerator, denominator, threshold),
    );

    expect(observed, [false, true, true]);
  });

  test('operation parity: original UTC, sequence and ID order', () {
    final recent = DateTime.utc(2026, 12, 28, 7, 0, 1);
    final older = DateTime.utc(2026, 12, 28, 7);
    final input = [
      _Observation(olderId, older, 99, boundary + BigInt.one),
      _Observation(equalId, recent, 2, boundary),
      _Observation(earlierSequenceId, recent, 1, boundary + BigInt.one),
      _Observation(lowerId, recent, 2, boundary - BigInt.one),
    ];
    const expected = [
      (id: lowerId, passes: false),
      (id: equalId, passes: true),
      (id: earlierSequenceId, passes: true),
      (id: olderId, passes: true),
    ];

    expect(_decisionPage(input, denominator, threshold).items, expected);
    expect(
      _decisionPage(input.reversed, denominator, threshold).items,
      expected,
    );
  });
}
