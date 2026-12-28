import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:test/test.dart';

const firstId = 'b1704e7c-50b8-4711-9d5c-222222222222';
const secondId = 'b1704e7c-50b8-4711-9d5c-333333333333';

enum _Use { study }

final class _Entry {}

typedef _ReadRequest = ({int? checkpoint, String? cursor});

final class _Reader implements ReadPort<_ReadRequest, Page<String>, _Use> {
  _Reader(this.snapshot);

  final ReadSnapshot<Page<String>> snapshot;
  final calls = <(_ReadRequest, QueryContext<_Use>)>[];

  @override
  Future<Result<ReadSnapshot<Page<String>>>> read(
    _ReadRequest request,
    QueryContext<_Use> context,
  ) async {
    calls.add((request, context));
    return Ok(snapshot);
  }
}

final class _Writer<M extends CommandMeta>
    implements DurableCommandPort<String, RevisionRef<_Entry>, M> {
  _Writer(this.result);

  final Result<RevisionRef<_Entry>> result;
  final calls = <(String, M)>[];

  @override
  Future<Result<RevisionRef<_Entry>>> execute(String request, M meta) async {
    calls.add((request, meta));
    return result;
  }
}

void main() {
  final library = LibraryId(firstId);
  final actor = ActorId('synthetic:author');
  final operation = OperationId('synthetic:edit');
  final revision = RevisionId(secondId);
  final reference = RevisionRef(
    id: EntityId<_Entry>(firstId),
    revisionId: revision,
  );
  final instant = DateTime.utc(2026, 12, 28, 12);

  test(
    'current library read carries context without requiring a learner',
    () async {
      final sources = [reference];
      final reasons = ['synthetic reason'];
      final snapshot = ReadSnapshot(
        value: Page(items: ['entry'], nextCursor: 'page:2', truncated: true),
        sourceRevisions: sources,
        reasons: reasons,
      );
      final reader = _Reader(snapshot);
      final query = QueryContext(
        libraryId: library,
        context: _Use.study,
        asOf: instant.toLocal(),
        view: QueryView.current,
      );
      sources.clear();
      reasons.clear();

      final first = await reader.read((checkpoint: null, cursor: null), query);
      expect(
        first,
        isA<Ok<ReadSnapshot<Page<String>>>>().having(
          (result) => result.value,
          'snapshot',
          same(snapshot),
        ),
      );
      await reader.read((
        checkpoint: null,
        cursor: snapshot.value.nextCursor,
      ), query);

      expect(reader.calls.first.$2.libraryId, library);
      expect(reader.calls.first.$2.learnerId, isNull);
      expect(reader.calls.first.$2.context, _Use.study);
      expect(reader.calls.first.$2.asOf, instant);
      expect(reader.calls.first.$2.asOf.isUtc, isTrue);
      expect(reader.calls.first.$2.view, QueryView.current);
      expect(reader.calls.last.$1.cursor, 'page:2');
      expect(reader.calls.last.$2, same(reader.calls.first.$2));
      expect(snapshot.sourceRevisions, [reference]);
      expect(snapshot.reasons, ['synthetic reason']);
      expect(() => snapshot.sourceRevisions.clear(), throwsUnsupportedError);
      expect(() => snapshot.reasons.clear(), throwsUnsupportedError);
    },
  );

  test(
    'historical performance reads can carry a caller-selected checkpoint',
    () async {
      final reader = _Reader(
        ReadSnapshot(value: Page(items: const <String>[], truncated: false)),
      );
      final learner = LearnerId(secondId);
      final query = QueryContext(
        libraryId: library,
        learnerId: learner,
        context: _Use.study,
        asOf: instant,
        view: QueryView.historical,
      );

      final result = await reader.read((checkpoint: 17, cursor: null), query);
      expect(result, isA<Ok<ReadSnapshot<Page<String>>>>());
      expect(reader.calls.single.$1.checkpoint, 17);
      expect(reader.calls.single.$2.learnerId, learner);
      expect(reader.calls.single.$2.view, QueryView.historical);
    },
  );

  test(
    'creation and update ports receive their own metadata variants',
    () async {
      final creator = _Writer<CreateCommandMeta>(Ok(reference));
      final updater = _Writer<UpdateCommandMeta>(Ok(reference));
      final creation = CreateCommandMeta(
        libraryId: library,
        actorId: actor,
        operationId: OperationId('synthetic:create'),
      );
      final update = UpdateCommandMeta(
        libraryId: library,
        actorId: actor,
        operationId: operation,
        expectedRevision: revision,
      );

      final created = await creator.execute('create entry', creation);
      final updated = await updater.execute('edit entry', update);
      expect(created, same(creator.result));
      expect(updated, same(updater.result));
      expect(creator.calls.single, ('create entry', creation));
      expect(updater.calls.single, ('edit entry', update));
      expect(creation.expectedRevision, isNull);
      expect(update.expectedRevision, revision);
    },
  );

  test('operation keys are scoped by both library and actor', () {
    final base = CreateCommandMeta(
      libraryId: library,
      actorId: actor,
      operationId: operation,
    );
    final otherLibrary = CreateCommandMeta(
      libraryId: LibraryId(secondId),
      actorId: actor,
      operationId: operation,
    );
    final otherActor = UpdateCommandMeta(
      libraryId: library,
      actorId: ActorId('synthetic:reviewer'),
      operationId: operation,
      expectedRevision: revision,
    );

    expect(base.key, (
      libraryId: library,
      actorId: actor,
      operationId: operation,
    ));
    expect(otherLibrary.key, isNot(base.key));
    expect(otherActor.key, isNot(base.key));
  });

  test('durable command results distinguish both conflict codes', () async {
    final input = UpdateCommandMeta(
      libraryId: library,
      actorId: actor,
      operationId: operation,
      expectedRevision: revision,
    );
    for (final (code, expected) in [
      (ErrorCode.revisionConflict, 'REVISION_CONFLICT'),
      (ErrorCode.idempotencyConflict, 'IDEMPOTENCY_CONFLICT'),
    ]) {
      final writer = _Writer<UpdateCommandMeta>(
        Err(code, 'Synthetic conflict'),
      );
      final result = await writer.execute('edit entry', input);
      expect(
        result,
        isA<Err<RevisionRef<_Entry>>>().having(
          (error) => error.code.value,
          'stable code',
          expected,
        ),
      );
    }
  });
}
