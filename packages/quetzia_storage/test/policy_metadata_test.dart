import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_storage/src/policy_metadata.dart';
import 'package:quetzia_storage/src/policy_writer.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import 'storage_test.dart' as fixture;
import 'migration_test.dart' as migration;

PolicyMetadata metadata(
  int n, {
  String? selector,
  String kind = 'ADAPTIVE_V2',
  int version = 1,
  Map<String, Object?>? payload,
  String source = 'synthetic',
}) => PolicyMetadata(
  policyId: EntityId<Policy>(fixture.id(100)),
  revisionId: RevisionId(fixture.id(n)),
  kind: kind,
  selectorVersion: selector,
  payload: payload ?? {'consistency': 'explicit', 'threshold': 7},
  payloadSchemaVersion: version,
  sourceRef: source,
);

final differentOperation = CreateCommandMeta(
  libraryId: fixture.library,
  actorId: fixture.actor,
  operationId: OperationId('other'),
);
void main() {
  late Directory dir;
  late LibraryStore store;
  late Database db;
  setUp(() async {
    dir = Directory.systemTemp.createTempSync('quetzia-policy');
    addTearDown(() => dir.deleteSync(recursive: true));
    store = fixture.value(await migration.open(dir, create: true));
    addTearDown(() => store.close());
    db = sqlite3.open(p.join(dir.path, 'library.db'));
    addTearDown(db.close);
  });
  Future<PolicyResolution> read(int n) async => fixture
      .value(
        await store.policies.read(RevisionId(fixture.id(n)), fixture.context),
      )
      .value;
  test(
    'US2 explicit selectors, v1 and unknown formats preserve source',
    () async {
      final records = [
        metadata(101, selector: '2.0'),
        metadata(102, selector: '2.1'),
        metadata(103, selector: 'v1', kind: 'DISTINCT_FAMILIES'),
        metadata(104, selector: '9.0'),
        metadata(105),
        metadata(106, selector: '2.1', version: 99),
      ];
      final saved = fixture.value(
        await store.policies.execute(records, fixture.creation),
      );
      expect(saved.map((v) => v.status), [
        PolicyStatus.resolved,
        PolicyStatus.resolved,
        PolicyStatus.unsupported,
        PolicyStatus.unsupported,
        PolicyStatus.configurationPending,
        PolicyStatus.unsupported,
      ]);
      for (var i = 0; i < records.length; i++) {
        final actual = await read(101 + i);
        expect(actual.metadata.selectorVersion, records[i].selectorVersion);
        expect(actual.metadata.payload, records[i].payload);
      }
      expect((await read(105)).requireSelector(), isA<Err>());
      expect(fixture.value((await read(102)).requireSelector()), '2.1');
    },
  );
  test(
    'US2 exact registry mapping is internal and production registry is empty',
    () {
      final record = metadata(107);
      final registry = PolicyRegistry([
        PolicyRegistryEntry(
          id: 'fixture-entry',
          policyId: record.policyId,
          revisionId: record.revisionId,
          kind: record.kind,
          selectorVersion: '2.0',
          evidenceRef: 'fixture-evidence',
        ),
      ]);
      final resolution = registry.resolve(record);
      expect(resolution.selectorVersion, '2.0');
      expect(resolution.source, 'migration_registry');
      expect(record.selectorVersion, isNull);
      expect(
        PolicyRegistry.production.resolve(record).status,
        PolicyStatus.configurationPending,
      );
      expect(
        registry.resolve(metadata(108)).status,
        PolicyStatus.configurationPending,
      );
      expect(
        () => registry.resolve(metadata(107, selector: '2.1')),
        throwsA(isA<PolicyConflict>()),
      );
      expect(
        () => registry.resolve(metadata(107, kind: 'different')),
        throwsA(isA<PolicyConflict>()),
      );
      expect(
        () =>
            PolicyRegistry([registry.entries.single, registry.entries.single]),
        throwsA(isA<PolicyConflict>()),
      );
    },
  );
  test(
    'US2 canonical replay and restart preserve rows and timestamp',
    () async {
      final record = metadata(
        109,
        payload: {
          'b': {'y': 2, 'x': 1},
          'a': [3, 4],
        },
      );
      await store.policies.execute([record], fixture.creation);
      final before = db
          .select('SELECT * FROM me_policy_revision')
          .map((r) => r.values.toList())
          .toList();
      final resolution = await read(109);
      expect(resolution.metadata.revisionId, record.revisionId);
      await store.policies.execute([
        metadata(
          109,
          payload: {
            'a': [3, 4],
            'b': {'x': 1, 'y': 2},
          },
        ),
      ], fixture.creation);
      expect(
        db
            .select('SELECT * FROM me_policy_revision')
            .map((r) => r.values.toList())
            .toList(),
        before,
      );
      await store.close();
      store = fixture.value(await migration.open(dir));
      expect((await read(109)).metadata.payload, record.payload);
      expect(db.select('SELECT * FROM me_selector_resolution'), hasLength(1));
    },
  );
  test(
    'US3 conflict rolls back whole batch and preserves original metadata',
    () async {
      await store.policies.execute([
        metadata(110, selector: '2.0'),
      ], fixture.creation);
      final result = await store.policies.execute([
        metadata(111),
        metadata(110, selector: '2.1'),
      ], differentOperation);
      expect((result as Err).code, ErrorCode.revisionConflict);
      expect(
        (await store.policies.read(
          RevisionId(fixture.id(111)),
          fixture.context,
        ) as Err).code,
        ErrorCode.unknownReference,
      );
      expect((await read(110)).selectorVersion, '2.0');
      expect(db.select('SELECT * FROM me_policy_revision'), hasLength(1));
      expect(db.select('SELECT * FROM me_selector_resolution'), hasLength(1));
    },
  );
  test('US3 invalid inputs and limits fail before writing', () async {
    for (final records in [
      [metadata(120, selector: ' ')],
      [metadata(120, version: 0)],
      [metadata(120, source: ' ')],
      [
        metadata(120, payload: {'n': double.nan}),
      ],
      [
        metadata(120, payload: {'value': 'x' * 1048576}),
      ],
      List.generate(1001, (i) => metadata(200 + i)),
    ]) {
      expect(
        (await store.policies.execute(records, fixture.creation) as Err).code,
        ErrorCode.invalidInput,
      );
    }
    expect(db.select('SELECT * FROM me_policy_revision'), isEmpty);
    final valid = metadata(120, payload: {'value': 'x' * (1048576 - 12)});
    expect(await store.policies.execute([valid], fixture.creation), isA<Ok>());
  });
  test('US3 scope, permission and close rules apply to policy ports', () async {
    final denied = CreateCommandMeta(
      libraryId: fixture.library,
      actorId: ActorId('other'),
      operationId: OperationId('x'),
    );
    expect(
      (await store.policies.execute([metadata(121)], denied) as Err).code,
      ErrorCode.permissionDenied,
    );
    final wrong = QueryContext(
      libraryId: LibraryId(fixture.id(500)),
      learnerId: fixture.learner,
      context: fixture.profile,
      asOf: fixture.context.asOf,
      view: QueryView.current,
    );
    expect(
      (await store.policies.read(
        RevisionId(fixture.id(121)),
        wrong,
      ) as Err).code,
      ErrorCode.incompatibleContext,
    );
    expect(db.select('SELECT * FROM me_policy_revision'), isEmpty);
    await store.close();
    expect(
      await store.policies.execute([metadata(121)], fixture.creation),
      isA<Err>(),
    );
    expect(
      await store.policies.read(RevisionId(fixture.id(121)), fixture.context),
      isA<Err>(),
    );
  });

  test(
    'US2 registry-backed resolution is persisted without changing source',
    () async {
      final record = metadata(130).normalized();
      final registry = PolicyRegistry([
        PolicyRegistryEntry(
          id: 'synthetic',
          policyId: record.policyId,
          revisionId: record.revisionId,
          kind: record.kind,
          selectorVersion: '2.0',
          evidenceRef: 'test-fixture',
        ),
      ]);
      db.execute('PRAGMA foreign_keys=ON');
      db.execute('BEGIN IMMEDIATE');
      try {
        adaptPolicies(
          db,
          [record],
          fixture.FixedClock().nowUtc,
          registry: registry,
        );
        db.execute('COMMIT');
      } catch (_) {
        db.execute('ROLLBACK');
        rethrow;
      }
      final resolution = await read(130);
      expect(resolution.selectorVersion, '2.0');
      expect(resolution.metadata.selectorVersion, isNull);
      expect(resolution.registryEntryId, 'synthetic');
      expect(resolution.source, 'migration_registry');
      expect(db.select('PRAGMA foreign_key_check'), isEmpty);
      expect(
        () => db.execute('DELETE FROM me_policy_revision'),
        throwsA(isA<SqliteException>()),
      );
      expect(
        () => db.execute(
          "UPDATE me_selector_resolution SET resolution_source='missing'",
        ),
        throwsA(isA<SqliteException>()),
      );
    },
  );
  test(
    'US3 source fields, nested JSON and entry mismatches remain distinct',
    () async {
      final original = metadata(131);
      await store.policies.execute([original], fixture.creation);
      for (final changed in [
        metadata(131, source: 'different'),
        metadata(131, kind: 'other'),
        metadata(131, version: 2),
        metadata(131, payload: {'changed': true}),
        PolicyMetadata(
          policyId: EntityId<Policy>(fixture.id(999)),
          revisionId: original.revisionId,
          kind: original.kind,
          payload: original.payload,
          payloadSchemaVersion: 1,
          sourceRef: original.sourceRef,
        ),
      ]) {
        expect(
          (await store.policies.execute([
            changed,
          ], differentOperation) as Err).code,
          ErrorCode.revisionConflict,
        );
      }
      final cyclic = <String, Object?>{};
      cyclic['loop'] = cyclic;
      expect(
        (await store.policies.execute([
          metadata(132, payload: cyclic),
        ], fixture.creation) as Err).code,
        ErrorCode.invalidInput,
      );
      expect(
        (await store.policies.execute([
          metadata(132, payload: {'value': Object()}),
        ], fixture.creation) as Err).code,
        ErrorCode.invalidInput,
      );
    },
  );
  test(
    'US2 caller mutations cannot change queued or returned metadata',
    () async {
      final nested = <String, Object?>{
        'list': [1, 2],
      };
      final record = metadata(133, payload: nested);
      final write = store.policies.execute([record], fixture.creation);
      (nested['list'] as List).add(3);
      final saved = fixture.value(await write).single;
      expect(saved.metadata.payload['list'], [1, 2]);
      expect(
        () => (saved.metadata.payload['list'] as List).add(4),
        throwsUnsupportedError,
      );
    },
  );
  test('US3 batch exactly at limit and library mismatch', () async {
    final watch = Stopwatch()..start();
    expect(
      await store.policies.execute(
        List.generate(1000, (i) => metadata(2000 + i)),
        fixture.creation,
      ),
      isA<Ok>(),
    );
    print('1000 policies in ${watch.elapsedMilliseconds} ms');
    expect(db.select('SELECT * FROM me_policy_revision'), hasLength(1000));
    final wrong = CreateCommandMeta(
      libraryId: LibraryId(fixture.id(9000)),
      actorId: fixture.actor,
      operationId: OperationId('wrong'),
    );
    expect(
      (await store.policies.execute([metadata(134)], wrong) as Err).code,
      ErrorCode.incompatibleContext,
    );
  });
}
