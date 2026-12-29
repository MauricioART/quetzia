import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_storage/src/migrations.dart';
import 'package:quetzia_storage/src/recovery.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import 'migration_test.dart' as m;
import 'policy_metadata_test.dart' as policies;
import 'recovery_probe.dart' show cuts;
import 'storage_test.dart' as f;

Future<void> probe(Directory dir, String mode, int expected) async {
  final child = await Process.start(
    p.join(
      p.dirname(Platform.resolvedExecutable),
      Platform.isWindows ? 'dart.exe' : 'dart',
    ),
    ['--suppress-analytics', 'run', 'test/recovery_probe.dart', dir.path, mode],
  );
  final errors = child.stderr.transform(systemEncoding.decoder).join();
  final output = child.stdout.drain<void>();
  final code = await child.exitCode.timeout(
    const Duration(seconds: 45),
    onTimeout: () async {
      if (child.kill(ProcessSignal.sigkill)) await child.exitCode;
      throw StateError('Probe timeout: $mode');
    },
  );
  await output;
  expect(code, expected, reason: await errors);
}

void main() {
  late Directory dir;
  late String path;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('recovery');
    path = p.join(dir.path, 'library.db');
    addTearDown(() => dir.deleteSync(recursive: true));
  });
  List<Directory> copies() => dir.listSync().whereType<Directory>().toList();
  Future<void> rejected(String reason) async {
    final dirs = copies().map((d) => d.path).toSet();
    final original = File(path).readAsBytesSync();
    for (var i = 0; i < 2; i++) {
      final result = await observeOpening((point) {
        if (point == OpeningPoint.writer) fail('writer must not be opened');
      }, () => m.open(dir));
      if (result is Ok<LibraryStore>) await result.value.close();
      final err = result as Err<LibraryStore>;
      expect(err.code, ErrorCode.storageError);
      expect(err.details, {
        'reason': reason,
        'action': reason == 'future_schema' ? 'use_compatible_app' : 'preserve',
        'retryable': false,
      });
      expect(File(path).readAsBytesSync(), original);
      expect(copies().map((d) => d.path).toSet(), dirs);
    }
  }

  for (final v in [6, 2147483647, 0, -1]) {
    test('US2 refuse version $v twice', () async {
      final db = m.legacy(dir);
      db.userVersion = v;
      db.close();
      await rejected(v > 5 ? 'future_schema' : 'unknown_schema');
    });
  }
  for (final entry in {'empty': '', 'garbage': 'this is not sqlite'}.entries) {
    test('US2 reject ${entry.key} without initialization', () async {
      File(path).writeAsStringSync(entry.value);
      await rejected(
        entry.key == 'empty' ? 'unknown_schema' : 'invalid_library',
      );
    });
  }
  for (final change in [
    'DELETE FROM schema_migration WHERE version=1',
    "UPDATE schema_migration SET checksum='bad'",
    'DROP INDEX attempts_by_learner',
    "UPDATE act_attempt_draft SET attempt_id='orphan'",
  ]) {
    for (final version in [1, 2, 3, 4, 5]) {
      test('US2 v$version invalid library $change', () async {
        m.legacy(dir).close();
        if (version == 2) {
          final old = sqlite3.open(path);
          applyPolicySchema(old, f.FixedClock().nowUtc());
          old.close();
        }
        if (version == 3) {
          final old = sqlite3.open(path);
          m.addV3(old);
          old.close();
        }
        if (version == 4) {
          final old = sqlite3.open(path);
          m.addV4(old);
          old.close();
        }
        if (version == 5) {
          final migrated = f.value(await m.open(dir));
          await migrated.close();
        }
        final db = sqlite3.open(path);
        db.execute('PRAGMA foreign_keys=OFF');
        db.execute(change);
        db.close();
        await rejected('invalid_library');
      });
    }
  }
  test('US2 future version and committed data only in WAL', () async {
    m.legacy(dir).close();
    await f.value(await m.open(dir)).close();
    final base = File(path).readAsBytesSync();
    await probe(dir, 'future', 70);
    final wal = File('$path-wal');
    expect(wal.lengthSync(), greaterThan(32));
    expect(File(path).readAsBytesSync(), base);
    final committedWal = wal.readAsBytesSync();
    await rejected('future_schema');
    expect(wal.readAsBytesSync(), committedWal);
    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    addTearDown(db.close);
    expect(db.userVersion, 6);
    expect(
      db
          .select('SELECT payload_ref FROM act_attempt_draft')
          .single
          .values
          .single,
      'wal-sentinel',
    );
  }, timeout: const Timeout(Duration(minutes: 1)));
  test('US2 unknown policy selector survives v5 reopening', () async {
    final first = f.value(await m.open(dir, create: true));
    final record = policies.metadata(109, selector: '9.0');
    f.value(await first.policies.execute([record], f.creation));
    await first.close();
    final store = f.value(await m.open(dir));
    addTearDown(store.close);
    final policy = f
        .value(await store.policies.read(record.revisionId, f.context))
        .value;
    expect(policy.status, PolicyStatus.unsupported);
    expect(policy.metadata.selectorVersion, '9.0');
    expect((policy.requireSelector() as Err).code, ErrorCode.policyBlocked);
  });

  Map<String, List<Map<String, Object?>>> snapshot(String file, int version) {
    final db = sqlite3.open(file, mode: OpenMode.readOnly);
    try {
      expect(db.userVersion, version);
      validateSchema(db);
      return m.rows(db);
    } finally {
      db.close();
    }
  }

  for (final cut in [OpeningPoint.deliveriesApplied, OpeningPoint.committed]) {
    test('v3 crash at ${cut.name} preserves A', () async {
      final old = m.legacy(dir);
      m.addV3(old);
      final before = m.rows(old);
      old.close();
      await probe(dir, cut.name, 71 + cuts.indexOf(cut));
      expect(snapshot(p.join(copies().single.path, 'library.db'), 3), before);
      if (cut == OpeningPoint.deliveriesApplied)
        expect(snapshot(path, 3), before);
      for (var i = 0; i < 2; i++) {
        await f.value(await m.open(dir)).close();
        final after = snapshot(path, 5);
        for (final name in ['outbox', 'command_result', 'sqlite_sequence']) {
          expect(after[name], before[name]);
        }
        expect(after['consumer_delivery'], isEmpty);
      }
    }, timeout: const Timeout(Duration(minutes: 1)));
  }
  for (final cut in cuts) {
    for (final crash in [false, true]) {
      test('US1 ${crash ? 'exit' : 'exception'} at ${cut.name}', () async {
        final source = m.legacy(dir);
        final original = m.rows(source);
        source.close();
        final debris = dir.createTempSync('pre-v3-');
        final partial = File(p.join(debris.path, 'library.db'))
          ..writeAsStringSync('truncated');
        if (crash) {
          await probe(dir, 'wal', 70);
          expect(File('$path-wal').lengthSync(), greaterThan(32));
          original['act_attempt_draft']!.single['payload_ref'] = 'wal-sentinel';
          await probe(dir, cut.name, 71 + cuts.indexOf(cut));
        } else {
          final result = await observeOpening((point) {
            if (point == cut) throw StateError('private-draft $path');
          }, () => m.open(dir));
          if (result is Ok<LibraryStore>) await result.value.close();
          final err = result as Err;
          final ref = err.details['backup'] as String;
          expect(p.isAbsolute(ref), false);
          expect(err.details, {
            'backup': ref,
            'backupVerified': cut != OpeningPoint.reserved,
            'reason': cut == OpeningPoint.reserved
                ? 'backup_failed'
                : cut == OpeningPoint.committed
                ? 'reader_failed'
                : 'migration_failed',
            'action': 'retry_open',
            'retryable': true,
          });
          expect(err.message, isNot(contains('private-draft')));
          expect(err.message, isNot(contains(path)));
        }
        final committed = cut == OpeningPoint.committed;
        final beforeRetry = snapshot(path, committed ? 5 : 1);
        void checkRows(Map<String, List<Map<String, Object?>>> actual) {
          for (final entry in original.entries) {
            if (entry.key == 'schema_migration') {
              expect(actual[entry.key]!.first, entry.value.first);
            } else {
              expect(actual[entry.key], entry.value, reason: entry.key);
            }
          }
        }

        checkRows(beforeRetry);
        final staging = copies().singleWhere((d) => d.path != debris.path);
        final backup = File(p.join(staging.path, 'library.db'));
        if (cut != OpeningPoint.reserved)
          expect(snapshot(backup.path, 1), original);
        for (var attempt = 0; attempt < 2; attempt++) {
          final watch = Stopwatch()..start();
          final store = f.value(await m.open(dir));
          try {
            print('open ${cut.name} #$attempt ${watch.elapsedMicroseconds} us');
            expect(
              store.migrationBackup,
              (!committed && attempt == 0) ? isNotNull : isNull,
            );
            store.discard();
            final state = f.value(await store.read(f.request, f.context)).value;
            expect(state.submission, f.id(9));
            expect(state.decision, 'accepted');
            expect(
              state.draft?.payload,
              crash ? 'wal-sentinel' : 'private-draft',
            );
            expect(state.draft?.version, 2);
            expect(state.consent, false);
            expect(state.omissions, 1);
          } finally {
            await store.close();
          }
          final migrated = snapshot(path, 5);
          checkRows(migrated);
          expect(migrated['schema_migration'], hasLength(5));
          expect(copies(), hasLength(committed ? 2 : 3));
          expect(partial.readAsStringSync(), 'truncated');
          if (cut != OpeningPoint.reserved)
            expect(snapshot(backup.path, 1), original);
        }
      }, timeout: const Timeout(Duration(minutes: 2)));
    }
  }
  test('US1 damaged backup never qualifies for migration', () async {
    final db = m.legacy(dir);
    final before = m.rows(db);
    db.close();
    final err = await observeOpening((point) {
      if (point == OpeningPoint.copied) {
        File(p.join(copies().single.path, 'library.db'))
            .writeAsStringSync('partial');
      }
    }, () => m.open(dir)) as Err;
    expect(err.details['reason'], 'backup_failed');
    expect(err.details['backupVerified'], false);
    expect(snapshot(path, 1), before);
    await f.value(await m.open(dir)).close();
    expect(copies(), hasLength(2));
  });

  void checkError(Result<LibraryStore> result, String reason, String action) {
    final err = result as Err;
    expect(err.code, ErrorCode.storageError);
    expect(err.details, {
      'reason': reason,
      'action': action,
      'retryable': action == 'wait' || action == 'retry_open',
    });
    expect(err.message, 'Library storage unavailable');
  }

  test('US1 backup for a different library cannot be used', () async {
    m.legacy(dir).close();
    final err = await observeOpening((point) {
      if (point == OpeningPoint.copied) {
        final db = sqlite3.open(p.join(copies().single.path, 'library.db'));
        db.execute('UPDATE library_scope SET library_id=?', [f.id(199)]);
        db.close();
      }
    }, () => m.open(dir)) as Err;
    expect(err.details['reason'], 'backup_failed');
    expect(err.details['backupVerified'], false);
    snapshot(path, 1);
    await f.value(await m.open(dir)).close();
  });

  for (final (cause, reason) in [
    (FileSystemException('private'), 'filesystem'),
    (StateError('private'), 'configuration'),
    (
      SqliteException(
        extendedResultCode: SqlError.SQLITE_IOERR,
        message: 'private',
      ),
      'sqlite',
    ),
  ]) {
    test('US3 bounded $reason diagnostics', () async {
      m.legacy(dir).close();
      final result = await observeOpening((point) {
        if (point == OpeningPoint.inspect) throw cause;
      }, () => m.open(dir));
      checkError(result, reason, 'preserve');
      expect(copies(), isEmpty);
      await f.value(await m.open(dir)).close();
    });
  }
  test('US3 missing original and directory preserve existing copies', () async {
    final saved = dir.createTempSync('pre-v2-');
    m.legacy(saved).close();
    checkError(await m.open(dir), 'missing', 'preserve');
    checkError(
      await m.open(Directory(p.join(dir.path, 'missing'))),
      'directory',
      'preserve',
    );
    expect(File(path).existsSync(), false);
    snapshot(p.join(saved.path, 'library.db'), 1);
  });
  test('US3 invalid context never discloses or creates backup', () async {
    m.legacy(dir).close();
    for (final result in [
      await m.open(dir, owner: EntityId<Profile>(f.id(101))),
      await LibraryStore.open(
        directory: dir,
        profile: f.profile,
        library: LibraryId(f.id(102)),
        learner: f.learner,
        actor: f.actor,
        clock: f.FixedClock(),
      ),
    ]) {
      final err = result as Err;
      expect(err.code, ErrorCode.incompatibleContext);
      expect(err.details, isEmpty);
    }
    expect(copies(), isEmpty);
    await f.value(await m.open(dir)).close();
  });
  test('US3 owner remains active after competing opens', () async {
    m.legacy(dir).close();
    final store = f.value(await m.open(dir));
    try {
      checkError(await m.open(dir), 'in_use', 'wait');
      await probe(dir, 'locked', 75);
      expect(
        f.value(await store.read(f.request, f.context)).value.omissions,
        1,
      );
    } finally {
      await store.close();
    }
    await f.value(await m.open(dir)).close();
  }, timeout: const Timeout(Duration(minutes: 1)));
  test('US3 busy lock releases reservation', () async {
    final db = m.legacy(dir);
    db.execute('BEGIN EXCLUSIVE');
    try {
      checkError(await m.open(dir), 'busy', 'wait');
    } finally {
      db.execute('ROLLBACK');
      db.close();
    }
    await f.value(await m.open(dir)).close();
  });
  test(
    'US3 application never upgrades permissions when inspection fails',
    () async {
      m.legacy(dir).close();
      final failed = await observeOpening((point) {
        if (point == OpeningPoint.writer) fail('writer reached');
        if (point == OpeningPoint.inspect)
          throw SqliteException(
            extendedResultCode: 264,
            message: 'sensitive $path',
          );
      }, () => m.open(dir));
      checkError(failed, 'recovery_required', 'preserve');
      expect(copies(), isEmpty);
      await f.value(await m.open(dir)).close();
    },
  );
  test(
    'US3 failures before and after reservation retain only own reference',
    () async {
      m.legacy(dir).close();
      final seen = <String>{};
      for (final stage in [
        OpeningPoint.beforeCopy,
        OpeningPoint.reserved,
        OpeningPoint.reserved,
      ]) {
        final failed = await observeOpening((point) {
          if (point == stage) throw FileSystemException('private-draft', path);
        }, () => m.open(dir)) as Err;
        expect(failed.message, 'Library storage unavailable');
        expect(failed.details['reason'], 'backup_failed');
        if (stage == OpeningPoint.beforeCopy) {
          expect(
            failed.details.keys,
            unorderedEquals(['reason', 'action', 'retryable']),
          );
        } else {
          expect(failed.details['backupVerified'], false);
          final ref = failed.details['backup'] as String;
          expect(p.isRelative(ref), true);
          expect(p.isWithin(dir.path, p.join(dir.path, ref)), true);
          expect(seen.add(ref), true);
        }
      }
      expect(copies(), hasLength(2));
      await f.value(await m.open(dir)).close();
      expect(copies(), hasLength(3));
    },
  );
  test(
    'US3 lost commit acknowledgement preserves files until revalidation',
    () async {
      m.legacy(dir).close();
      final err = await observeOpening((point) {
        if (point == OpeningPoint.commitReturned)
          throw StateError('simulated uncertainty');
      }, () => m.open(dir)) as Err;
      expect(err.details['reason'], 'recovery_required');
      expect(err.details['action'], 'preserve');
      expect(err.details['retryable'], false);
      expect(err.details['backupVerified'], true);
      snapshot(path, 5);
      final next = f.value(await m.open(dir));
      expect(next.migrationBackup, isNull);
      await next.close();
    },
  );
  test(
    'US3 writer rechecks identity even after successful inspection',
    () async {
      m.legacy(dir).close();
      final err = await observeOpening((point) {
        if (point == OpeningPoint.writer) {
          final db = sqlite3.open(path);
          db.execute('UPDATE library_scope SET library_id=?', [f.id(345)]);
          db.close();
        }
      }, () => m.open(dir)) as Err;
      expect(err.code, ErrorCode.incompatibleContext);
      expect(copies(), isEmpty);
    },
  );
  test('US3 failed reader releases handles after commit', () async {
    m.legacy(dir).close();
    final err = await observeOpening((point) {
      if (point == OpeningPoint.readerReady)
        throw FileSystemException('private', path);
    }, () => m.open(dir)) as Err;
    expect(err.details['reason'], 'reader_failed');
    expect(err.details['backupVerified'], true);
    expect(err.details['action'], 'retry_open');
    await f.value(await m.open(dir)).close();
    expect(copies(), hasLength(1));
  });

  test(
    'rollback restores a v2 origin if command tables fail before commit',
    () async {
      final old = m.legacy(dir);
      applyPolicySchema(old, f.FixedClock().nowUtc());
      final before = m.rows(old);
      old.close();
      final result = await observeOpening((point) {
        if (point == OpeningPoint.commandsApplied)
          throw StateError('interrupt');
      }, () => m.open(dir));
      final failure = result as Err;
      expect(failure.details['backupVerified'], true);
      expect(snapshot(path, 2), before);
      expect(
        snapshot(p.join(dir.path, failure.details['backup'] as String), 2),
        before,
      );
      await f.value(await m.open(dir)).close();
      expect(snapshot(path, 5)['command_result'], isEmpty);
    },
  );
}
