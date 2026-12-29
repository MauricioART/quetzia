import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';
final library = LibraryId(id(1));
final profile = EntityId<Profile>(id(2));
final learner = LearnerId(id(3));
final actor = ActorId('authorized');
final attempt = EntityId<Attempt>(id(5));
final request = (
  submitted: EntityId<Attempt>(id(4)),
  draft: attempt,
  purpose: 'memory',
  goal: EntityId<Goal>(id(6)),
  need: EntityId<Need>(id(7)),
);
const stamp = '2026-12-28T10:00:00.000000Z';

final class FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.parse(stamp);
}

final context = QueryContext(
  libraryId: library,
  learnerId: learner,
  context: profile,
  asOf: FixedClock().nowUtc(),
  view: QueryView.current,
);
final creation = CreateCommandMeta(
  libraryId: library,
  actorId: actor,
  operationId: OperationId('create'),
);
UpdateCommandMeta update(RevisionId revision, String key) => UpdateCommandMeta(
  libraryId: library,
  actorId: actor,
  operationId: OperationId(key),
  expectedRevision: revision,
);
T value<T>(Result<T> result) => (result as Ok<T>).value;
void seed(Database db) {
  db.execute('PRAGMA foreign_keys=ON');
  for (final n in [4, 5]) {
    db.execute('INSERT INTO act_attempt VALUES(?,?,?,?,?)', [
      id(n),
      learner.value,
      id(8),
      id(n + 10),
      stamp,
    ]);
  }
  db.execute('INSERT INTO act_submission VALUES(?,?,?,?)', [
    id(4),
    id(9),
    'answer',
    stamp,
  ]);
  db.execute('INSERT INTO act_assessment_revision VALUES(?,?,?,?,?,?)', [
    id(10),
    id(9),
    1,
    'accepted',
    'synthetic',
    stamp,
  ]);
  for (final n in [1, 2]) {
    db.execute('INSERT INTO tutor_consent_revision VALUES(?,?,?,?,?,?)', [
      id(20 + n),
      learner.value,
      'memory',
      n,
      2 - n,
      stamp,
    ]);
  }
  db.execute('INSERT INTO plan_window_outcome VALUES(?,?,?,?,?,?,?)', [
    learner.value,
    id(6),
    id(7),
    id(11),
    1,
    'missed',
    'v1',
  ]);
}

final class FailingClock implements Clock {
  @override
  DateTime nowUtc() => throw StateError('Interrupted creation');
}

void main() {
  late Directory dir;
  late LibraryStore store;
  late Database db;
  Future<Result<LibraryStore>> open({
    bool create = false,
    Directory? root,
    EntityId<Profile>? owner,
    LibraryId? lib,
  }) => LibraryStore.open(
    directory: root ?? dir,
    profile: owner ?? profile,
    library: lib ?? library,
    learner: learner,
    actor: actor,
    clock: FixedClock(),
    create: create,
    busyTimeoutMs: 50,
  );
  Future<StudyState> read() async =>
      value(await store.read(request, context)).value;
  setUp(() async {
    dir = Directory.systemTemp.createTempSync('quetzia');
    addTearDown(() => dir.deleteSync(recursive: true));
    store = value(await open(create: true));
    addTearDown(() => store.close());
    db = sqlite3.open(p.join(dir.path, 'library.db'));
    addTearDown(db.close);
    seed(db);
  });
  test('US1 retry after interrupted initialization', () async {
    final other = dir.createTempSync();
    final failed = await LibraryStore.open(
      directory: other,
      profile: profile,
      library: library,
      learner: learner,
      actor: actor,
      clock: FailingClock(),
      create: true,
    );
    expect(failed, isA<Err>());
    final retry = value(await open(root: other, create: true));
    await retry.close();
    expect(await open(root: other, create: true), isA<Err>());
  });
  test('US1 catalog and integrity', () async {
    print('SQLite ${sqlite3.version}');
    expect(
      db.select(
        "select name from sqlite_schema where type='table' and name not like 'sqlite_%'",
      ),
      hasLength(14),
    );
    expect(
      db.select('pragma foreign_key_list(navigation_state)').single['table'],
      'library_scope',
    );
    expect(
      db.select('pragma foreign_key_list(consumer_delivery)').single['table'],
      'outbox',
    );
    expect(
      db.select('pragma index_info(deliveries_by_state)').map((r) => r['name']),
      ['consumer', 'state', 'event_id'],
    );
    expect(db.select('pragma journal_mode').single.values.single, 'wal');
    expect(db.select('pragma integrity_check').single.values.single, 'ok');
    expect(db.select('pragma foreign_key_check'), isEmpty);
    for (final sql in [
      "DELETE FROM act_attempt WHERE attempt_id='${id(4)}'",
      "INSERT INTO act_attempt_draft VALUES('absent','r',1,'x','t')",
      "INSERT INTO act_attempt_draft VALUES('${id(5)}','r',0,'x','t')",
      'INSERT INTO plan_window_outcome SELECT * FROM plan_window_outcome',
      'INSERT INTO act_submission SELECT * FROM act_submission',
      'UPDATE tutor_consent_revision SET granted=2',
    ]) {
      expect(() => db.execute(sql), throwsA(isA<SqliteException>()));
    }
    expect(
      db
          .select('pragma index_info(omissions_by_need)')
          .map((row) => row['name']),
      ['learner_id', 'goal_id', 'need_id'],
    );
    expect(
      db
          .select('pragma foreign_key_list(act_assessment_revision)')
          .single['table'],
      'act_submission',
    );
    await store.close();
    expect(
      (await open(owner: EntityId<Profile>(id(91))) as Err).code,
      ErrorCode.incompatibleContext,
    );
    store = value(await open());
    expect(
      db
          .select('select version from schema_migration ORDER BY version')
          .map((r) => r['version']),
      [1, 2, 3, 4, 5],
    );
  });
  test('US1 separate libraries and missing file', () async {
    final other = dir.createTempSync();
    expect(await open(root: other), isA<Err>());
    final lib = LibraryId(id(71));
    final owner = EntityId<Profile>(id(72));
    final second = value(
      await open(root: other, lib: lib, owner: owner, create: true),
    );
    addTearDown(second.close);
    final otherContext = QueryContext(
      libraryId: lib,
      learnerId: learner,
      context: owner,
      asOf: context.asOf,
      view: QueryView.current,
    );
    expect(await second.read(request, context), isA<Err>());
    final otherDb = sqlite3.open(p.join(other.path, 'library.db'));
    try {
      seed(otherDb);
      otherDb.execute(
        "UPDATE act_assessment_revision SET decision_ref='different'",
      );
    } finally {
      otherDb.close();
    }
    expect(
      value(await second.read(request, otherContext)).value.decision,
      'different',
    );
    expect((await read()).decision, 'accepted');
    expect((await read()).submission, id(9));
  });
  test('US2 QZ-12 discard, reopen and preserve confirmed facts', () async {
    final first = value(
      await store.execute((attempt: attempt, payload: 'first'), creation),
    );
    final saved = value(
      await store.execute((
        attempt: attempt,
        payload: 'second',
      ), update(first.revision, 'replace')),
    );
    expect(saved.version, 2);
    final before = await read();
    expect(before.draft, saved);
    expect(before.submission, id(9));
    expect(before.decision, 'accepted');
    expect(before.consent, false);
    expect(before.omissions, 1);
    store.discard();
    expect(await read(), before);
    await store.close();
    store = value(await open());
    expect(await read(), before);
    expect(db.select('select * from act_submission'), hasLength(1));
    expect(db.select('select * from tutor_consent_revision'), hasLength(2));
  });
  test('US2 permissions and invalid transitions', () async {
    final denied = CreateCommandMeta(
      libraryId: library,
      actorId: ActorId('foreign'),
      operationId: OperationId('x'),
    );
    expect(
      (await store.execute((
        attempt: attempt,
        payload: 'x',
      ), denied) as Err).code,
      ErrorCode.permissionDenied,
    );
    expect(
      (await store.execute((
        attempt: request.submitted,
        payload: 'x',
      ), creation) as Err).code,
      ErrorCode.invalidState,
    );
    expect(
      (await store.execute((
        attempt: EntityId<Attempt>(id(90)),
        payload: 'x',
      ), creation) as Err).code,
      ErrorCode.unknownReference,
    );
    expect(
      (await store.execute((
        attempt: attempt,
        payload: ' ',
      ), creation) as Err).code,
      ErrorCode.invalidInput,
    );
    expect((await read()).draft, isNull);
  });
  test(
    'US2 historical and cross-learner requests cannot reuse cached data',
    () async {
      await read();
      for (final view in QueryView.values) {
        final denied = QueryContext(
          libraryId: library,
          learnerId: view == QueryView.current ? LearnerId(id(88)) : learner,
          context: profile,
          asOf: context.asOf,
          view: view,
        );
        expect(
          (await store.read(request, denied) as Err).code,
          ErrorCode.incompatibleContext,
        );
      }
    },
  );
  test(
    'US3 closing drains accepted operations and rejects new writes',
    () async {
      final write = store.execute((
        attempt: attempt,
        payload: 'finish',
      ), creation);
      final closing = store.close();
      expect(
        await store.execute((attempt: attempt, payload: 'late'), creation),
        isA<Err>(),
      );
      await closing;
      store = value(await open());
      expect((await read()).draft, value(await write));
    },
  );
  test('US3 only one update wins and invalidates cached state', () async {
    final saved = value(
      await store.execute((attempt: attempt, payload: 'first'), creation),
    );
    expect((await read()).draft, saved);
    final results = await Future.wait([
      for (final key in ['one', 'two'])
        store.execute((
          attempt: attempt,
          payload: key,
        ), update(saved.revision, key)),
    ]);
    expect(results.whereType<Ok<Draft>>(), hasLength(1));
    expect(
      results.whereType<Err<Draft>>().single.code,
      ErrorCode.revisionConflict,
    );
    expect((await read()).draft?.version, 2);
  });
  test('US3 committed reads, busy rollback and retry', () async {
    db.execute('BEGIN IMMEDIATE');
    db.execute('UPDATE plan_window_outcome SET omitted=0');
    expect((await read()).omissions, 1);
    final command = (attempt: attempt, payload: 'retry');
    final busy = await store.execute(command, creation) as Err;
    expect(busy.details['retryable'], true);
    expect(db.select('select * from act_attempt_draft'), isEmpty);
    db.execute('COMMIT');
    store.discard();
    expect((await read()).omissions, 0);
    expect(value(await store.execute(command, creation)).version, 1);
  });
  test(
    'US3 another process respects the lock and releases it on exit',
    () async {
      Future<void> probe(String mode) async {
        final result = await Process.run(
          p.join(
            p.dirname(Platform.resolvedExecutable),
            Platform.isWindows ? 'dart.exe' : 'dart',
          ),
          ['--suppress-analytics', 'run', 'test/probe.dart', dir.path, mode],
        );
        expect(result.exitCode, 0, reason: '${result.stdout} ${result.stderr}');
      }

      await store.execute((attempt: attempt, payload: 'saved'), creation);
      await probe('locked');
      await store.close();
      await probe('exit');
      store = value(await open());
      expect((await read()).draft?.payload, 'saved');
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test('US3 single owner and release', () async {
    expect((await open() as Err).details['retryable'], true);
    await store.close();
    expect(await store.read(request, context), isA<Err>());
    store = value(await open());
  });
}
