import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift/drift.dart'
    show QueryExecutor, QueryExecutorUser, OpeningDetails;
import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/src/command_writer.dart';
import 'package:quetzia_storage/src/outbox.dart';
import 'package:quetzia_storage/src/schema_v5.dart' show currentSchemaVersion;
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import 'command_probe.dart' as probe;
import 'storage_test.dart' as f;
import 'migration_test.dart' as m;

class _Reader implements QueryExecutorUser {
  @override
  int get schemaVersion => currentSchemaVersion;
  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

void main() {
  late Directory dir;
  late String path;
  Database writer() {
    final db = sqlite3.open(path, mode: OpenMode.readWrite);
    db.execute('PRAGMA foreign_keys=ON');
    return db;
  }

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('outbox');
    addTearDown(() => dir.deleteSync(recursive: true));
    path = p.join(dir.path, 'library.db');
    m.legacy(dir).close();
    await f.value(await m.open(dir)).close();
  });
  void state(Database db, int effects, int events) {
    expect(
      db
          .select('SELECT draft_version FROM act_attempt_draft')
          .single
          .values
          .single,
      2 + effects,
    );
    expect(db.select('SELECT * FROM command_result'), hasLength(effects));
    expect(db.select('SELECT * FROM outbox'), hasLength(events));
  }

  test('canonical hash matches approved draft vector', () {
    final bytes = commandHash('draft.save', f.id(1), f.creation, {
      'payload_ref': 'ref-a',
    });
    expect(
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(),
      'b1923d0ca5f5f91ef7966c0a4988b2745972a181624cc107cc9a0b15afdeed06',
    );
  });
  test('rejection after mutation and last event collision roll back the whole command', () {
    final db = writer();
    addTearDown(db.close);
    expect(
      (probe.submit(db, 1, reject: true) as Err).code,
      ErrorCode.policyBlocked,
    );
    state(db, 0, 0);
    f.value(probe.submit(db, 1, start: 401));
    expect(
      () => probe.submit(db, 2, operation: 'second'),
      throwsA(isA<SqliteException>()),
    );
    state(db, 1, 1);
    f.value(probe.submit(db, 2, operation: 'second', start: 402));
    state(db, 2, 3);
  });
  test('pages keep gaps, causal IDs and scope, and never consume', () async {
    final db = writer();
    addTearDown(db.close);
    f.value(probe.submit(db, 2));
    db.execute("UPDATE sqlite_sequence SET seq=10 WHERE name='outbox'");
    f.value(probe.submit(db, 1, operation: 'next', start: 405));
    db.execute(
      """UPDATE outbox SET schema_version=99,refs_json='{"predecessor":7}' WHERE seq=11""",
    );
    final plan = db.select('EXPLAIN QUERY PLAN $outboxPageSql', [
      f.library.value,
      0,
      2,
    ]);
    expect(
      plan.map((row) => row['detail']).join(),
      contains('INTEGER PRIMARY KEY'),
    );
    expect(
      () => db.execute('DELETE FROM command_result'),
      throwsA(isA<SqliteException>()),
    );
    final reader = NativeDatabase.opened(
      sqlite3.open(path, mode: OpenMode.readOnly),
    );
    addTearDown(reader.close);
    await reader.ensureOpen(_Reader());
    for (final bad in [-1, 0, 101]) {
      expect(
        (await readOutbox(
          reader,
          f.library,
          afterSeq: 0,
          limit: bad,
        ) as Err).code,
        ErrorCode.invalidInput,
      );
    }
    expect(
      (await readOutbox(reader, f.library, afterSeq: -1, limit: 2) as Err).code,
      ErrorCode.invalidInput,
    );
    for (var turn = 0; turn < 2; turn++) {
      var cursor = 0;
      for (final seq in [1, 2, 11]) {
        final page = f.value(
          await readOutbox(reader, f.library, afterSeq: cursor, limit: 1),
        );
        expect(page.items.single.seq, seq);
        expect(page.more, seq != 11);
        if (seq == 2)
          expect(page.items.single.predecessor, RevisionId(f.id(500)));
        if (seq == 11) expect(page.items.single.version, 99);
        cursor = page.position;
      }
      final empty = f.value(
        await readOutbox(reader, f.library, afterSeq: cursor, limit: 1),
      );
      expect(empty.position, 11);
      expect(empty.items, isEmpty);
    }
    expect(
      f
          .value(
            await readOutbox(
              reader,
              LibraryId(f.id(88)),
              afterSeq: 0,
              limit: 1,
            ),
          )
          .items,
      isEmpty,
    );
    expect(
      db.select('SELECT * FROM outbox').map((e) => e.values.join()).join(),
      isNot(contains('private-draft')),
    );
    state(db, 2, 3);
  });
  for (final count in [0, 1, 2]) {
    for (final point in CommandPoint.values) {
      test('exit at ${point.name} with $count events', () async {
        final dart = p.join(
          p.dirname(Platform.resolvedExecutable),
          Platform.isWindows ? 'dart.exe' : 'dart',
        );
        final child = await Process.run(dart, [
          '--suppress-analytics',
          'run',
          'test/command_probe.dart',
          path,
          point.name,
          '$count',
        ]);
        expect(
          child.exitCode,
          80 + point.index,
          reason: child.stderr.toString(),
        );
        final committed = point == CommandPoint.committed;
        for (var i = 0; i < 2; i++) {
          await f.value(await m.open(dir)).close();
          final db = writer();
          try {
            final done = committed || i > 0;
            state(db, done ? 1 : 0, done ? count : 0);
            final before = m.rows(db);
            final result = probe.submit(db, count) as Ok<int>;
            expect(result.value, count);
            expect(result.warnings, ['fixture']);
            state(db, 1, count);
            if (done) expect(m.rows(db), before);
            expect(
              db
                  .select('SELECT event_id FROM outbox ORDER BY seq')
                  .map((row) => row['event_id']),
              [for (var n = 0; n < count; n++) f.id(400 + n)],
            );
          } finally {
            db.close();
          }
        }
      }, timeout: const Timeout(Duration(minutes: 2)));
    }
  }
}
