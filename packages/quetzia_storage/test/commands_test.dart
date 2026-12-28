import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:quetzia_storage/src/command_writer.dart';
import 'package:test/test.dart';

import 'migration_test.dart' as m;
import 'storage_test.dart' as f;
import 'policy_metadata_test.dart' show metadata;

void main() {
  late Directory dir;
  late LibraryStore store;
  late Database db;
  final input = (attempt: f.attempt, payload: 'private-sentinel');
  final next = (attempt: f.attempt, payload: 'next');
  setUp(() async {
    dir = Directory.systemTemp.createTempSync('commands');
    addTearDown(() => dir.deleteSync(recursive: true));
    store = f.value(await m.open(dir, create: true));
    addTearDown(() => store.close());
    db = sqlite3.open(p.join(dir.path, 'library.db'));
    addTearDown(db.close);
    f.seed(db);
  });
  test(
    'simultaneous retries and historical replay preserve the current draft',
    () async {
      final both = await Future.wait([
        for (var i = 0; i < 2; i++) store.execute(input, f.creation),
      ]);
      final first = f.value(both.first);
      expect(f.value(both.last), first);
      final update = f.update(first.revision, 'update');
      final second = f.value(await store.execute(next, update));
      final third = f.value(
        await store.execute(input, f.update(second.revision, 'again')),
      );
      await store.close();
      store = f.value(await m.open(dir));
      expect(f.value(await store.execute(input, f.creation)), first);
      expect(f.value(await store.execute(next, update)), second);
      expect(
        f.value(await store.read(f.request, f.context)).value.draft,
        third,
      );
      final receipts = db.select('SELECT * FROM command_result');
      expect(receipts, hasLength(3));
      expect(
        receipts.map((r) => r['result_json']).join(),
        isNot(contains(input.payload)),
      );
      expect(db.select('SELECT * FROM outbox'), isEmpty);
    },
  );
  test(
    'operation identity spans commands, targets and expected revisions',
    () async {
      final first = f.value(await store.execute(input, f.creation));
      final saved = f.value(
        await store.execute(next, f.update(first.revision, 'update')),
      );
      for (final result in <Result<Object>>[
        await store.execute(next, f.creation),
        await store.execute((
          attempt: f.request.submitted,
          payload: input.payload,
        ), f.creation),
        await store.policies.execute([metadata(105)], f.creation),
        await store.execute(next, f.update(saved.revision, 'update')),
      ]) {
        expect((result as Err).code, ErrorCode.idempotencyConflict);
      }
      expect(
        (await store.execute(
          input,
          f.update(first.revision, 'new'),
        ) as Err).code,
        ErrorCode.revisionConflict,
      );
      expect(db.select('SELECT * FROM command_result'), hasLength(2));
    },
  );
  test('authorization precedes lookup even with a corrupt receipt', () async {
    f.value(await store.execute(input, f.creation));
    db.execute("UPDATE command_result SET result_json='{}'");
    db.execute('UPDATE act_attempt SET learner_id=? WHERE attempt_id=?', [
      f.id(99),
      f.attempt.value,
    ]);
    expect(
      (await store.execute(input, f.creation) as Err).code,
      ErrorCode.unknownReference,
    );
    db.execute('UPDATE act_attempt SET learner_id=? WHERE attempt_id=?', [
      f.learner.value,
      f.attempt.value,
    ]);
    expect(
      (await store.execute(input, f.creation) as Err).code,
      ErrorCode.storageError,
    );
    expect(
      db
          .select('SELECT draft_version FROM act_attempt_draft')
          .single
          .values
          .single,
      1,
    );
  });
  test('independent actors use separate keys on the same library', () async {
    f.value(await store.execute(input, f.creation));
    await store.close();
    final other = ActorId('other');
    store = f.value(
      await LibraryStore.open(
        directory: dir,
        profile: f.profile,
        library: f.library,
        learner: f.learner,
        actor: other,
        clock: f.FixedClock(),
      ),
    );
    expect(
      (await store.execute(input, f.creation) as Err).code,
      ErrorCode.permissionDenied,
    );
    final meta = CreateCommandMeta(
      libraryId: f.library,
      actorId: other,
      operationId: f.creation.operationId,
    );
    f.value(await store.policies.execute([metadata(110)], meta));
    expect(db.select('SELECT * FROM command_result'), hasLength(2));
  });
  test('policy replay preserves duplicates, rejects reordering and fails closed on missing data', () async {
    final a = metadata(111, payload: {'a': 1, 'b': 2});
    final b = metadata(112, selector: '2.1');
    final records = [a, b, a];
    final results = await Future.wait([
      for (var i = 0; i < 2; i++) store.policies.execute(records, f.creation),
    ]);
    for (final result in results) {
      expect(f.value(result).map((v) => v.selectorVersion), [
        null,
        '2.1',
        null,
      ]);
    }
    await store.close();
    store = f.value(await m.open(dir));
    final replay = f.value(
      await store.policies.execute([
        metadata(111, payload: {'b': 2, 'a': 1}),
        b,
        a,
      ], f.creation),
    );
    expect(
      replay.map((v) => v.metadata.revisionId),
      records.map((r) => r.revisionId),
    );
    expect(
      (await store.policies.execute([b, a, a], f.creation) as Err).code,
      ErrorCode.idempotencyConflict,
    );
    db.execute(
      'DELETE FROM me_selector_resolution WHERE policy_revision_id=?',
      [a.revisionId.value],
    );
    expect(
      (await store.policies.execute(records, f.creation) as Err).code,
      ErrorCode.storageError,
    );
    expect(db.select('SELECT * FROM command_result'), hasLength(1));
  });
  test('receipt failure rolls back mutation and permits retry', () async {
    db.execute(
      "CREATE TRIGGER stop_receipt BEFORE INSERT ON command_result BEGIN SELECT RAISE(ABORT,'failure'); END",
    );
    expect(
      (await store.execute(input, f.creation) as Err).code,
      ErrorCode.storageError,
    );
    expect(db.select('SELECT * FROM act_attempt_draft'), isEmpty);
    db.execute('DROP TRIGGER stop_receipt');
    expect(f.value(await store.execute(input, f.creation)).version, 1);
  });

  test(
    'lost acknowledgement retires writer and retry returns stored result',
    () async {
      final first = observeCommands((point) {
        if (point == CommandPoint.committed) throw StateError('lost response');
      }, () => store.execute(input, f.creation));
      final queued = store.execute(
        next,
        f.update(RevisionId(f.id(33)), 'queued'),
      );
      for (final response in [await first, await queued]) {
        expect((response as Err).details['reason'], 'reopen_required');
      }
      await store.close();
      store = f.value(await m.open(dir));
      final original = f
          .value(await store.read(f.request, f.context))
          .value
          .draft!;
      expect(f.value(await store.execute(input, f.creation)), original);
      expect(db.select('SELECT * FROM command_result'), hasLength(1));
    },
  );
  test('closed and unauthorized requests take precedence over invalid draft bodies', () async {
    final empty = (attempt: f.attempt, payload: '');
    final other = CreateCommandMeta(
      libraryId: f.library,
      actorId: ActorId('other'),
      operationId: f.creation.operationId,
    );
    expect(
      (await store.execute(empty, other) as Err).code,
      ErrorCode.permissionDenied,
    );
    await store.close();
    expect(
      (await store.execute(empty, f.creation) as Err).code,
      ErrorCode.storageError,
    );
  });
  test('changed scope and unsupported receipt version never apply a second mutation', () async {
    f.value(await store.execute(input, f.creation));
    db.execute('UPDATE library_scope SET profile_id=?', [f.id(130)]);
    expect(
      (await store.execute(input, f.creation) as Err).code,
      ErrorCode.incompatibleContext,
    );
    db.execute('UPDATE library_scope SET profile_id=?', [f.profile.value]);
    db.execute('UPDATE command_result SET result_version=2');
    expect(
      (await store.execute(input, f.creation) as Err).code,
      ErrorCode.storageError,
    );
    expect(db.select('SELECT * FROM command_result'), hasLength(1));
  });
}
