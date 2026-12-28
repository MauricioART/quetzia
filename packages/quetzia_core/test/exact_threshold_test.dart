import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:test/test.dart';

void main() {
  final threshold = BigInt.from(800000);

  test('compares below, at and above the inclusive threshold', () {
    expect(ExactThreshold.scale, 1000000);
    final denominator = BigInt.from(3);
    final boundary = threshold * denominator;

    for (final (offset, expected) in [(-1, false), (0, true), (1, true)]) {
      final result = ExactThreshold.meets(
        scaledNumerator: boundary + BigInt.from(offset),
        denominator: denominator,
        scaledThreshold: threshold,
      );
      expect(
        result,
        isA<Ok<bool>>().having((ok) => ok.value, 'value', expected),
      );
    }
  });

  test('keeps adjacent values distinct beyond the safe JS integer range', () {
    final denominator = BigInt.parse('9007199254740993');
    final boundary = threshold * denominator;
    final below = ExactThreshold.meets(
      scaledNumerator: boundary - BigInt.one,
      denominator: denominator,
      scaledThreshold: threshold,
    );
    final at = ExactThreshold.meets(
      scaledNumerator: boundary,
      denominator: denominator,
      scaledThreshold: threshold,
    );

    expect(below, isA<Ok<bool>>().having((ok) => ok.value, 'value', isFalse));
    expect(at, isA<Ok<bool>>().having((ok) => ok.value, 'value', isTrue));
  });

  test('rejects zero and negative denominators as invalid input', () {
    for (final denominator in [BigInt.zero, -BigInt.one]) {
      final result = ExactThreshold.meets(
        scaledNumerator: BigInt.zero,
        denominator: denominator,
        scaledThreshold: threshold,
      );
      expect(
        result,
        isA<Err<bool>>().having(
          (error) => error.code,
          'code',
          ErrorCode.invalidInput,
        ),
      );
    }
  });
}
