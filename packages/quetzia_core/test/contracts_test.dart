import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:test/test.dart';

const sampleId = 'd378f177-0452-4d04-a733-222222222222';
const nextId = 'd378f177-0452-4d04-a733-333333333333';

final class _Lesson {}

final class _Plan {}

final class _FixedClock implements Clock {
  _FixedClock(this.instant);

  final DateTime instant;

  @override
  DateTime nowUtc() => instant;
}

DateTime _referenceTime(Clock clock) => clock.nowUtc();

void main() {
  test('local UUIDs have typed identity and canonical casing', () {
    final library = LibraryId(sampleId.toUpperCase());
    expect(library.value, sampleId);
    expect(library, LibraryId(sampleId));
    expect(library.hashCode, LibraryId(sampleId).hashCode);
    expect(library, isNot(LearnerId(sampleId)));
    expect(EntityId<_Lesson>(sampleId), isNot(EntityId<_Plan>(sampleId)));
    expect(() => LibraryId('bad-id'), throwsFormatException);
    expect(() => RevisionId('$sampleId\n'), throwsFormatException);
  });

  test('references preserve entity and exact revision', () {
    final id = EntityId<_Lesson>(sampleId);
    final first = RevisionRef(id: id, revisionId: RevisionId(sampleId));
    final second = RevisionRef(id: id, revisionId: RevisionId(nextId));
    expect(first.id, id);
    expect(first.revisionId.value, sampleId);
    expect(first, isNot(second));
    expect(first, RevisionRef(id: id, revisionId: RevisionId(sampleId)));
  });

  test('actor and operation IDs preserve opaque keys and their types', () {
    final actor = ActorId('system:synthetic');
    final operation = OperationId('system:synthetic');
    expect(actor.value, operation.value);
    expect(actor, isNot(operation));
    expect(actor, ActorId('system:synthetic'));
    expect(() => OperationId(' '), throwsFormatException);
  });

  test('success and failure expose distinct typed results', () {
    final warnings = ['synthetic warning'];
    final details = <String, Object?>{'field': 'denominator'};
    final Result<int> success = Ok(42, warnings: warnings);
    final Result<int> failure = Err(
      ErrorCode.invalidInput,
      'Synthetic error',
      details: details,
    );
    warnings.clear();
    details.clear();

    switch (success) {
      case Ok(:final value, :final warnings):
        expect(value, 42);
        expect(warnings, ['synthetic warning']);
        expect(() => warnings.clear(), throwsUnsupportedError);
      case Err():
        fail('Expected success');
    }
    switch (failure) {
      case Ok():
        fail('Expected failure');
      case Err(:final code, :final message, :final details):
        expect(code.value, 'INVALID_INPUT');
        expect(message, 'Synthetic error');
        expect(details, {'field': 'denominator'});
        expect(() => details.clear(), throwsUnsupportedError);
    }
  });

  test('pages keep a stable snapshot, including an empty final page', () {
    final items = ['synthetic entry'];
    final page = Page(items: items, nextCursor: 'page:2', truncated: true);
    final last = Page<String>(items: const [], truncated: false);
    items.clear();

    expect(page.items, ['synthetic entry']);
    expect(() => page.items.clear(), throwsUnsupportedError);
    expect(page.nextCursor, 'page:2');
    expect(page.truncated, isTrue);
    expect(last.items, isEmpty);
    expect(last.nextCursor, isNull);
    expect(last.truncated, isFalse);
  });

  test('a consumer observes the injected UTC instant on repeat reads', () {
    final instant = DateTime.utc(2026, 12, 1, 10);
    final Clock clock = _FixedClock(instant);
    expect(_referenceTime(clock), instant);
    expect(_referenceTime(clock).isUtc, isTrue);
  });
}
