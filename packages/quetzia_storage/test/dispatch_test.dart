import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_storage/src/command_writer.dart';
import 'package:quetzia_storage/src/dispatch.dart';
import 'package:quetzia_storage/src/outbox.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import 'command_probe.dart' as producer;
import 'dispatch_probe.dart';
import 'migration_test.dart' as m;
import 'storage_test.dart' as f;

void main() {
  late Directory dir;
  late Database db;
  Future<LibraryStore> open(
    List<Subscription> consumers, {
    int pageSize = 1,
  }) async {
    final store = await start(dir, consumers, pageSize: pageSize);
    addTearDown(store.close);
    return store;
  }

  List<Row> marks() =>
      db.select('SELECT * FROM consumer_delivery ORDER BY consumer,event_id');
  List<Row> effects() =>
      db.select("SELECT * FROM outbox WHERE event_type='Effect' ORDER BY seq");
  setUp(() async {
    dir = Directory.systemTemp.createTempSync('dispatch');
    addTearDown(() => dir.deleteSync(recursive: true));
    m.legacy(dir).close();
    await f.value(await m.open(dir)).close();
    db = sqlite3.open(p.join(dir.path, 'library.db'));
    db.execute('PRAGMA foreign_keys=ON');
    addTearDown(db.close);
  });
  test(
    'US1 two consumers, concurrent signals, duplicate producer and two opens',
    () async {
      f.value(producer.submit(db, 1));
      final consumers = [local('first', 1000), local('second', 2000)];
      for (var i = 0; i < 2; i++) {
        final store = await open(consumers);
        await Future.wait([store.resumeDeliveries(), store.resumeDeliveries()]);
        await store.close();
        expect(effects().map((r) => r['event_id']), [f.id(1001), f.id(2001)]);
        expect(marks().map((r) => r['attempts']), [1, 1]);
        expect(marks().every((r) => r['state'] == 'done'), isTrue);
        expect(f.value(producer.submit(db, 1)), 1);
        expect(
          (producer.submit(db, 2) as Err).code,
          ErrorCode.idempotencyConflict,
        );
        expect(db.select('SELECT * FROM outbox'), hasLength(3));
      }
      expect(
        () => DispatchConfig([...consumers, consumers.first]),
        throwsArgumentError,
      );
      for (final size in [0, 101]) {
        expect(
          () => DispatchConfig(consumers, pageSize: size),
          throwsArgumentError,
        );
      }
    },
  );
  for (final cut in DeliveryPoint.values) {
    test('US1 crash at ${cut.name} is atomic', () async {
      f.value(producer.submit(db, 1));
      final dart = p.join(
        p.dirname(Platform.resolvedExecutable),
        Platform.isWindows ? 'dart.exe' : 'dart',
      );
      final child = await Process.run(dart, [
        '--suppress-analytics',
        'run',
        'test/dispatch_probe.dart',
        dir.path,
        cut.name,
      ]);
      expect(child.exitCode, 90 + cut.index, reason: child.stderr.toString());
      final expected = cut == DeliveryPoint.committed ? 1 : 0;
      expect(effects(), hasLength(expected));
      expect(marks(), hasLength(expected));
      for (var i = 0; i < 2; i++) {
        final store = await open([local('first', 1000)]);
        await store.resumeDeliveries();
        await store.close();
        expect(effects(), hasLength(1));
        expect(marks().single['attempts'], 1);
      }
    }, timeout: const Timeout(Duration(minutes: 1)));
  }
  test(
    'US1 rejection rolls back local work before persisting reason',
    () async {
      f.value(producer.submit(db, 1));
      final store = await open([
        Subscription(
          id: 'reject',
          versions: {
            'FixtureSaved': {1},
          },
          authorize: (_, _) => true,
          apply: (event, tx) {
            tx.emit(effect(event, 1000));
            return Err(ErrorCode.policyBlocked, 'private');
          },
        ),
      ]);
      await store.resumeDeliveries();
      expect(effects(), isEmpty);
      expect(marks().single['last_error'], 'retryable');
    },
  );
  test('US1 same-writer owner loses reply, reopens, reuses receipt and detects conflicts', () async {
    f.value(producer.submit(db, 1));
    final keys = <String>[];
    final firstReply = Completer<void>();
    var target = Completer<LibraryStore>();
    var payload = 'snapshot';
    var drop = true;
    final sub = Subscription(
      id: 'owner',
      versions: {
        'FixtureSaved': {1},
      },
      authorize: (_, _) => true,
      send: (event, operation) async {
        final store = await target.future;
        final key = operation('save');
        keys.add(key.value);
        final result = await store.execute((
          attempt: f.attempt,
          payload: payload,
        ), f.update(RevisionId(f.id(40)), key.value));
        if (drop) {
          firstReply.complete();
          throw StateError('lost');
        }
        return result;
      },
    );
    final first = await open([sub]);
    target.complete(first);
    await firstReply.future;
    await first.deliveriesIdle;
    expect(marks().single['state'], 'pending');
    await first.close();
    drop = false;
    payload = 'different';
    target = Completer<LibraryStore>();
    final second = await open([sub]);
    target.complete(second);
    await second.deliveriesIdle;
    expect(marks().single['last_error'], 'operation_conflict');
    payload = 'snapshot';
    await second.resumeDeliveries();
    await second.resumeDeliveries();
    expect(keys, hasLength(3));
    expect(keys.toSet(), hasLength(1));
    expect(marks().single['state'], 'done');
    expect(db.select('SELECT * FROM command_result'), hasLength(2));
    expect(
      db
          .select('SELECT draft_version FROM act_attempt_draft')
          .single
          .values
          .single,
      4,
    );
  });
  test('US1 late owner reply cannot confirm in a reopened store', () async {
    f.value(producer.submit(db, 1));
    final sent = Completer<void>(), reply = Completer<Result<Object?>>();
    final store = await open([
      Subscription(
        id: 'late',
        versions: {
          'FixtureSaved': {1},
        },
        authorize: (_, _) => true,
        send: (_, _) {
          sent.complete();
          return reply.future;
        },
      ),
    ]);
    await sent.future;
    final idle = store.deliveriesIdle;
    await store.close();
    await open([]);
    reply.complete(Ok(true));
    await idle;
    expect(marks(), isEmpty);
  });
  void publish(
    int revision, {
    int? needs,
    int entity = 5,
    String type = 'FixtureSaved',
    int? number,
    int version = 1,
    void Function()? signal,
  }) {
    final n = number ?? revision;
    final meta = CreateCommandMeta(
      libraryId: f.library,
      actorId: f.actor,
      operationId: OperationId('publish-$n'),
    );
    f.value(
      runCommand<int>(
        db: db,
        meta: meta,
        type: 'source',
        hash: commandHash('source', f.id(entity), meta, {
          'revision': revision,
          'needs': needs,
          'type': type,
          'version': version,
        }),
        authorize: () => null,
        apply: (emit) {
          emit(
            PendingEvent(
              id: EntityId(f.id(n + 10000)),
              type: type,
              version: version,
              entity: EntityId<Object>(f.id(entity)),
              revision: RevisionId(f.id(revision)),
              predecessor: needs == null ? null : RevisionId(f.id(needs)),
            ),
          );
          return Ok(n);
        },
        encode: (n) => {'n': n},
        decode: (r) => r['n'] as int,
        clock: f.FixedClock(),
        changed: () {},
        eventsCommitted: signal,
      ),
    );
  }

  Subscription ordered({Future<void> Function(LocalEnvelope)? recover}) =>
      Subscription(
        id: 'ordered',
        versions: {
          'FixtureSaved': {1},
          'Other': {1},
        },
        ordered: true,
        recover: recover,
        authorize: (_, _) => true,
        apply: (event, tx) {
          tx.emit(effect(event, 50000));
          return Ok(true);
        },
      );
  test(
    'US2 wait survives two opens and Y1 advances past X2 before X1',
    () async {
      publish(102, needs: 101);
      publish(201, entity: 6);
      publish(101, entity: 6, number: 301);
      publish(101, type: 'Other', number: 302);
      for (var i = 0; i < 2; i++) {
        final store = await open([ordered()]);
        await store.deliveriesIdle;
        await store.close();
        expect(marks().first['pending_revision_id'], f.id(101));
        expect(effects().map((row) => row['revision_id']), [
          f.id(201),
          f.id(101),
          f.id(101),
        ]);
      }
      publish(101);
      final store = await open([ordered()]);
      await store.deliveriesIdle;
      expect(effects().map((r) => r['revision_id']).toList().sublist(3), [
        f.id(101),
        f.id(102),
      ]);
      expect(marks().every((r) => r['state'] == 'done'), isTrue);
    },
  );
  test(
    'US2 owner restores exact event in next window without writer deadlock',
    () async {
      publish(102, needs: 101);
      var requests = 0;
      final store = await open([
        ordered(
          recover: (event) async {
            requests++;
            expect(event.predecessor, RevisionId(f.id(101)));
            publish(101);
          },
        ),
      ]);
      await store.deliveriesIdle;
      expect(requests, 1);
      expect(effects().map((r) => r['revision_id']), [f.id(101), f.id(102)]);
    },
  );
  test(
    'US2 cycles, missing revisions and another consumer cannot release waits',
    () async {
      publish(301, needs: 302);
      publish(302, needs: 301);
      publish(303, needs: 304);
      publish(401);
      final store = await open([local('independent', 1000), ordered()]);
      await store.deliveriesIdle;
      final result = f.value(await store.resumeDeliveries());
      expect(result.passes, 1);
      expect(marks().where((r) => r['state'] == 'waiting'), hasLength(3));
      expect(effects(), hasLength(5));
    },
  );
  test('US3 unknown format precedes decoding, independent event succeeds, support resumes', () async {
    publish(110, version: 99);
    publish(111);
    publish(112);
    db.execute(
      """UPDATE outbox SET refs_json='{"predecessor":7}' WHERE seq IN (1,3)""",
    );
    final store = await open([local('a', 1000)]);
    await store.deliveriesIdle;
    expect(marks().map((r) => r['last_error']), [
      'unsupported_version',
      null,
      'invalid_reference',
    ]);
    expect(effects(), hasLength(1));
    final first = EntityId<LocalEvent>(f.id(10110));
    final status = f.value(await store.deliveryStatus('a', first));
    expect(status.reason, 'unsupported_version');
    await store.close();
    final upgraded = await open([
      Subscription(
        id: 'a',
        versions: {
          'FixtureSaved': {1, 99},
        },
        authorize: (_, _) => true,
        decodePredecessor: (version, refs) =>
            version == 99 ? null : RevisionId(refs['predecessor'] as String),
        apply: (event, tx) {
          tx.emit(effect(event, 1000));
          return Ok(true);
        },
      ),
    ]);
    await upgraded.deliveriesIdle;
    expect(marks().first['state'], 'done');
    expect(effects(), hasLength(2));
  });
  test(
    'US3 authorization precedes decode and revocation rolls back local effects',
    () async {
      publish(101);
      publish(102);
      var allowed = false;
      var revoke = true;
      var decoded = 0;
      final sub = Subscription(
        id: 'privacy',
        versions: {
          'FixtureSaved': {1},
        },
        authorize: (scope, identity) =>
            scope.learner == f.learner &&
            (allowed || identity.revision == RevisionId(f.id(102))),
        decodePredecessor: (_, _) {
          decoded++;
          return null;
        },
        apply: (event, tx) {
          tx.emit(effect(event, 2000));
          if (revoke) allowed = false;
          return Ok(true);
        },
      );
      final store = await open([sub]);
      await store.deliveriesIdle;
      expect(decoded, 1);
      expect(effects(), hasLength(1));
      final id = EntityId<LocalEvent>(f.id(10101));
      expect(
        (await store.deliveryStatus('privacy', id) as Err).code,
        ErrorCode.permissionDenied,
      );
      expect(marks().first['last_error'], 'permission_denied');
      allowed = true;
      await store.resumeDeliveries();
      expect(effects(), hasLength(1));
      revoke = false;
      allowed = true;
      await store.resumeDeliveries();
      expect(effects(), hasLength(2));
      expect(f.value(await store.deliveryStatus('privacy', id)).state, 'done');
      db.execute('UPDATE library_scope SET profile_id=?', [f.id(900)]);
      publish(103);
      await store.resumeDeliveries();
      expect(effects(), hasLength(2));
      expect(marks(), hasLength(2));
      expect(await store.deliveryStatus('privacy', id), isA<Err>());
    },
  );
  test(
    'US3 owner response after revocation stays pending and redacted',
    () async {
      publish(111);
      var allowed = true;
      final store = await open([
        Subscription(
          id: 'other',
          versions: {
            'FixtureSaved': {1},
          },
          authorize: (_, _) => allowed,
          send: (event, operation) async {
            allowed = false;
            return Ok('private');
          },
        ),
      ]);
      await store.deliveriesIdle;
      expect(marks().single['last_error'], 'permission_denied');
      expect(marks().single.values.join(), isNot(contains('private')));
    },
  );
  test(
    'US3 schema rejects contradictory deliveries and protects events',
    () async {
      publish(111);
      final id = f.id(10111);
      for (final args in [
        ['waiting', 1, null, 'predecessor_missing'],
        ['waiting', 1, 'x' * 36, 'predecessor_missing'],
        ['waiting', 1, f.id(25), null],
        ['pending', 1, null, null],
        ['pending', 1, null, 'private'],
        ['done', 0, null, null],
        ['done', 1, f.id(25), null],
        ['done', 1, null, 'retryable'],
      ]) {
        expect(
          () => db.execute(
            "INSERT INTO consumer_delivery VALUES('x',?,?,?,?,?)",
            [id, ...args],
          ),
          throwsA(isA<SqliteException>()),
        );
      }
      db.execute(
        "INSERT INTO consumer_delivery VALUES('x',?,'done',1,NULL,NULL)",
        [id],
      );
      expect(
        () => db.execute('DELETE FROM outbox'),
        throwsA(isA<SqliteException>()),
      );
    },
  );
  test('reverse chain and completed history have bounded passes and indexed lookup', () async {
    const size = 12;
    for (var i = size; i >= 1; i--) {
      publish(100 + i, needs: i == 1 ? null : 99 + i);
    }
    final plan = db.select('EXPLAIN QUERY PLAN $predecessorSql', [
      'ordered',
      f.library.value,
      f.id(5),
      f.id(101),
      'FixtureSaved',
    ]);
    expect(
      plan.map((row) => row['detail']).join(),
      contains('events_by_revision'),
    );
    final watch = Stopwatch()..start();
    final store = await open([ordered()], pageSize: 5);
    final report = f.value(await store.resumeDeliveries());
    expect(report.passes, size);
    expect(report.completed, size);
    expect(effects().map((r) => r['revision_id']), [
      for (var i = 1; i <= size; i++) f.id(100 + i),
    ]);
    print(
      'reverse $size: ${report.passes} passes in ${watch.elapsedMilliseconds} ms including open',
    );
    await store.close();
    f.value(producer.submit(db, 200, operation: 'batch'));
    final consumer = Subscription(
      id: 'history',
      versions: {
        'FixtureSaved': {1},
      },
      authorize: (_, _) => true,
      apply: (_, _) => Ok(true),
    );
    final history = await open([consumer], pageSize: 100);
    await history.deliveriesIdle;
    watch.reset();
    final again = f.value(await history.resumeDeliveries());
    expect(again.skipped, 200 + size);
    expect(again.passes, 1);
    expect(again.completed, 0);
    print(
      'history ${again.skipped}: 1 pass in ${watch.elapsedMilliseconds} ms',
    );
  });
  test(
    'US1 derived events trigger another window without a user signal',
    () async {
      publish(200);
      final store = await open([
        local('producer', 1000),
        Subscription(
          id: 'listener',
          versions: {
            'Effect': {1},
          },
          authorize: (_, _) => true,
          apply: (_, _) => Ok(true),
        ),
      ]);
      await store.deliveriesIdle;
      expect(marks().map((r) => r['consumer']), ['listener', 'producer']);
      expect(marks().every((r) => r['state'] == 'done'), isTrue);
    },
  );
  test(
    'US1 notification failure does not obscure success or wake on replay',
    () async {
      var signals = 0;
      var committed = false;
      void broken() {
        signals++;
        committed = db.autocommit;
        throw StateError('lost signal');
      }

      publish(120, signal: broken);
      publish(120, signal: broken);
      expect(signals, 1);
      expect(committed, isTrue);
      final store = await open([local('first', 1000)]);
      await store.deliveriesIdle;
      expect(effects(), hasLength(1));
    },
  );
  test(
    'US1 uncertain confirmation retires the writer and reopens safely',
    () async {
      publish(401);
      final consumers = [local('first', 1000)];
      final store = await observeDelivery((point) {
        if (point == DeliveryPoint.committed)
          throw StateError('lost acknowledgement');
      }, () => open(consumers));
      await store.deliveriesIdle;
      expect(await store.resumeDeliveries(), isA<Err>());
      await store.close();
      final next = await open(consumers);
      await next.deliveriesIdle;
      expect(marks().single['attempts'], 1);
      expect(effects(), hasLength(1));
    },
  );
  test('US3 revoke between writer and owner call', () async {
    publish(101);
    var allowed = true;
    var calls = 0;
    final store = await open([
      Subscription(
        id: 'outgoing',
        versions: {
          'FixtureSaved': {1},
        },
        authorize: (_, _) {
          scheduleMicrotask(() {
            allowed = false;
          });
          return allowed;
        },
        send: (_, _) async {
          calls++;
          return Ok(true);
        },
      ),
    ]);
    await store.deliveriesIdle;
    expect(calls, 0);
    expect(marks().single['last_error'], 'permission_denied');
  });
}
