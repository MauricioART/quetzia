import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_storage/src/command_writer.dart';
import 'package:quetzia_storage/src/dispatch.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import 'command_probe.dart' as producer;
import 'storage_test.dart' as f;

void main() {
  late Directory root;
  late ProfileCoordinator host;
  var allowed = true;
  final clock = f.FixedClock();
  setUp(() {
    root = Directory.systemTemp.createTempSync('isolated-');
    addTearDown(() => root.deleteSync(recursive: true));
    allowed = true;
    host = ProfileCoordinator(
      root: root,
      clock: clock,
      authorize: (_) => allowed,
    );
    addTearDown(() => host.closeSession());
  });
  Future<ProfileSession> create(String id) async {
    f.value(await host.createProfile(OperationId(id), 'Same'));
    return host.session!;
  }

  String path(ProfilePair pair) => p.join(
    root.path,
    'profiles',
    pair.profile.value,
    'libraries',
    pair.library.value,
    'library.db',
  );
  test('revocation denies a warm cache and retained policy port', () async {
    final a = await create('a');
    f.value(await a.store.read(f.request, a.context));
    allowed = false;
    expect(
      (await a.store.read(f.request, a.context) as Err).code,
      ErrorCode.permissionDenied,
    );
    expect(
      await a.store.policies.read(RevisionId(f.id(1)), a.context),
      isA<Err>(),
    );
    expect(host.session, isNull);
  });

  test(
    'US1 cached reply pending at session retirement stays private',
    () async {
      final a = await create('a');
      f.value(await a.store.read(f.request, a.context));
      final response = a.store.read(f.request, a.context);
      final closed = host.closeSession();
      expect(await response, isA<Err>());
      await closed;
    },
  );
  test('US3 a permission loss during provisional open cancels publication even after regrant', () async {
    final a = await create('a');
    await host.closeSession();
    final entered = Completer<void>(), release = Completer<void>();
    host = ProfileCoordinator(
      root: root,
      clock: clock,
      authorize: (_) => allowed,
      resolveEntry: (_, _) async {
        entered.complete();
        await release.future;
        return ProfileEntry.home;
      },
    );
    final pending = host.selectLibrary(a.pair);
    await entered.future;
    allowed = false;
    host.refreshAccess();
    allowed = true;
    release.complete();
    expect(await pending, isA<Err>());
    expect(host.session, isNull);
  });

  test('new library has empty v5 position', () async {
    final a = await create('a');
    await host.closeSession();
    final db = sqlite3.open(path(a.pair));
    addTearDown(db.close);
    expect(db.userVersion, 5);
    expect(db.select('SELECT * FROM navigation_state'), isEmpty);
  });

  test(
    'US1 switch invalidates reads immediately and rejects stale sessions',
    () async {
      final a = await create('a');
      await host.closeSession();
      final b = await create('b');
      final pending = b.store.read(f.request, b.context);
      final policy = b.store.policies.read(RevisionId(f.id(4)), b.context);
      final changing = host.switchProfile(b, a.pair);
      expect(host.session, isNull);
      expect(await host.selectLibrary(a.pair), isA<Err>());
      expect(await host.switchProfile(b, a.pair), isA<Err>());
      expect(await pending, isA<Err>());
      expect(await policy, isA<Err>());
      final reopened = f.value(await changing);
      await b.invalidated;
      expect(reopened.pair, a.pair);
      expect(await host.switchProfile(a, b.pair), isA<Err>());
      expect(
        f.value(await host.switchProfile(reopened, a.pair)),
        same(reopened),
      );
      final last = f.value(await host.switchProfile(reopened, b.pair));
      expect(last.pair, b.pair);
      expect(await b.store.read(f.request, b.context), isA<Err>());
    },
  );
  test('US1 close during destination resolution cancels activation', () async {
    final a = await create('a');
    await host.closeSession();
    final b = await create('b');
    await host.closeSession();
    final entered = Completer<void>(), release = Completer<void>();
    var pause = false;
    host = ProfileCoordinator(
      root: root,
      clock: clock,
      resolveEntry: (_, source) async {
        if (pause) {
          entered.complete();
          await release.future;
        }
        return ProfileEntry.home;
      },
    );
    final current = f.value(await host.reopenLast())!;
    pause = true;
    final switching = host.switchProfile(current, a.pair);
    await entered.future;
    final close = host.closeSession();
    release.complete();
    expect(await switching, isA<Err>());
    await close;
    expect(host.session, isNull);
    expect(f.value(await host.listProfiles()).selected, b.pair);
  });
  test(
    'US1 occupied destination keeps previous preference and allows retry',
    () async {
      final other = ProfileCoordinator(root: root, clock: clock);
      addTearDown(other.closeSession);
      final b = f.value(await other.createProfile(OperationId('b'), 'B'));
      final a = await create('a');
      final result = await host.switchProfile(a, b.pair) as Err;
      expect(result.details['reason'], 'in_use');
      expect(host.session, isNull);
      expect(f.value(await host.listProfiles()).selected, a.pair);
      await other.closeSession();
      expect(f.value(await host.selectLibrary(b.pair)).pair, b.pair);
    },
  );

  NavigationBlock block(ProfilePair pair, int number) => (
    pair: pair,
    id: EntityId<StudyBlock>(f.id(number)),
    sourceRevision: RevisionId(f.id(90)),
  );
  ProfileCoordinator local({BlockAccess? access}) => ProfileCoordinator(
    root: root,
    clock: clock,
    resolveEntry: (_, _) async => ProfileEntry.home,
    blockAccess: access ?? (_, _) => true,
  );
  test(
    'US2 two offline starts keep separate visits and idempotent receipts',
    () async {
      host = local();
      final a = await create('a');
      final first = block(a.pair, 10), second = block(a.pair, 11);
      expect(f.value(await a.resumeCandidate()), isNull);
      final op = OperationId('first');
      final r1 = f.value(await a.rememberBlock(first, op));
      final old = f.value(await a.resumeCandidate())!;
      final saving = a.rememberBlock(second, OperationId('next'), expected: r1);
      final stale = a.openCandidate(old);
      final r2 = f.value(await saving);
      expect(f.value(await stale), isNull);
      expect(f.value(await a.rememberBlock(first, op)), r1);
      expect(
        (await a.rememberBlock(second, op) as Err).code,
        ErrorCode.idempotencyConflict,
      );
      expect(
        (await a.rememberBlock(
          first,
          OperationId('stale'),
          expected: r1,
        ) as Err).code,
        ErrorCode.revisionConflict,
      );
      await host.closeSession();
      final b = await create('b');
      final other = block(b.pair, 10);
      expect(await b.rememberBlock(first, op), isA<Err>());
      f.value(await b.rememberBlock(other, op));
      expect(f.value(await b.openCandidate(old)), isNull);
      await host.closeSession();
      for (var i = 0; i < 2; i++) {
        host = local();
        final current = f.value(await host.reopenLast())!;
        expect(
          f.value(
            await current.openCandidate(
              f.value(await current.resumeCandidate())!,
            ),
          ),
          other,
        );
        final back = f.value(await host.switchProfile(current, a.pair));
        expect(f.value(await back.openCandidate(old)), isNull);
        expect(f.value(await back.positionRevision()), r2);
        expect(
          f.value(
            await back.openCandidate(f.value(await back.resumeCandidate())!),
          ),
          second,
        );
        await host.switchProfile(back, b.pair);
        await host.closeSession();
      }
      final db = sqlite3.open(path(a.pair));
      addTearDown(db.close);
      expect(db.select('SELECT * FROM command_result'), hasLength(2));
      expect(db.select('SELECT * FROM outbox'), isEmpty);
    },
  );
  test(
    'US3 permission or source change hides the offer and prevents replay',
    () async {
      var version = RevisionId(f.id(90));
      host = local(
        access: (scope, ref) =>
            scope.pair == ref.pair && version == ref.sourceRevision,
      );
      final a = await create('a');
      final first = block(a.pair, 1);
      final op = OperationId('one');
      f.value(await a.rememberBlock(first, op));
      final offer = f.value(await a.resumeCandidate())!;
      final pending = a.openCandidate(offer);
      version = RevisionId(f.id(91));
      expect(f.value(await pending), isNull);
      expect(f.value(await a.resumeCandidate()), isNull);
      expect(
        (await a.rememberBlock(first, op) as Err).code,
        ErrorCode.permissionDenied,
      );
      expect(a.entry, ProfileEntry.home);
      await host.closeSession();
      host = ProfileCoordinator(
        root: root,
        clock: clock,
        resolveEntry: (_, _) async => ProfileEntry.home,
      );
      final again = f.value(await host.reopenLast())!;
      expect(f.value(await again.resumeCandidate()), isNull);
    },
  );
  test('US3 revoked write is denied at the writer and a new grant cannot revive the session', () async {
    host = ProfileCoordinator(
      root: root,
      clock: clock,
      authorize: (_) => allowed,
      blockAccess: (_, _) => true,
      resolveEntry: (_, _) async => ProfileEntry.home,
    );
    final a = await create('a');
    final pending = a.rememberBlock(block(a.pair, 10), OperationId('one'));
    allowed = false;
    host.refreshAccess();
    allowed = true;
    expect(await pending, isA<Err>());
    await a.invalidated;
    await host.closeSession();
    expect(a.isCurrent, isFalse);
    final again = f.value(await host.reopenLast())!;
    expect(f.value(await again.positionRevision()), isNull);
  });
  test('US2 accepted visit drains in origin while switching', () async {
    host = local();
    final a = await create('a');
    await host.closeSession();
    final b = await create('b');
    final ref = block(b.pair, 4);
    final pending = b.rememberBlock(ref, OperationId('save'));
    final next = f.value(await host.switchProfile(b, a.pair));
    await pending;
    expect(f.value(await next.positionRevision()), isNull);
    final back = f.value(await host.switchProfile(next, b.pair));
    expect(
      f.value(await back.openCandidate(f.value(await back.resumeCandidate())!)),
      ref,
    );
  });

  test(
    'US2 interrupted write rolls back without leaking the storage error',
    () async {
      host = local();
      final a = await create('a');
      final first = block(a.pair, 1);
      final previous = f.value(
        await a.rememberBlock(first, OperationId('first')),
      );
      final next = block(a.pair, 2);
      final operation = OperationId('second');
      final failed = await observeCommands((point) {
        if (point == CommandPoint.receipt) {
          throw SqliteException(
            extendedResultCode: 13,
            message: 'full ${root.path}',
          );
        }
      }, () => a.rememberBlock(next, operation, expected: previous)) as Err;
      expect(failed.code, ErrorCode.storageError);
      expect('${failed.message} ${failed.details}', isNot(contains(root.path)));
      expect(
        f.value(await a.openCandidate(f.value(await a.resumeCandidate())!)),
        first,
      );
      f.value(await a.rememberBlock(next, operation, expected: previous));
      expect(
        f.value(await a.openCandidate(f.value(await a.resumeCandidate())!)),
        next,
      );
    },
  );

  test(
    'US2 lost acknowledgement retires store and allows safe replay',
    () async {
      host = local();
      final a = await create('a');
      final ref = block(a.pair, 6);
      final op = OperationId('lost');
      final failed = await observeCommands((point) {
        if (point == CommandPoint.committed) throw StateError('reply lost');
      }, () => a.rememberBlock(ref, op)) as Err;
      expect(failed.details['reason'], 'reopen_required');
      await a.invalidated;
      final reopened = f.value(await host.reopenLast())!;
      final receipt = f.value(await reopened.rememberBlock(ref, op));
      expect(f.value(await reopened.positionRevision()), receipt);
    },
  );

  test('US2 offline startup and resume use local metadata only', () async {
    var attempts = 0, checks = 0;
    Never unexpectedConnection() {
      attempts++;
      throw StateError('Unexpected network access');
    }

    await IOOverrides.runZoned(
      () async {
        host = local(
          access: (_, ref) {
            checks++;
            return true;
          },
        );
        final a = await create('offline');
        await host.closeSession();
        for (final saved in [false, true]) {
          final timer = Stopwatch()..start();
          final session = f.value(await host.reopenLast())!;
          final open = timer.elapsedMicroseconds;
          final offer = f.value(await session.resumeCandidate());
          final lookup = timer.elapsedMicroseconds - open;
          if (saved) {
            expect(
              f.value(await session.openCandidate(offer!)),
              block(a.pair, 1),
            );
          } else {
            expect(offer, isNull);
            f.value(
              await session.rememberBlock(block(a.pair, 1), OperationId('one')),
            );
          }
          timer.reset();
          await host.closeSession();
          print(
            'saved=$saved open_us=$open lookup_us=$lookup close_us=${timer.elapsedMicroseconds}',
          );
        }
      },
      socketConnect: (_, _, {sourceAddress, sourcePort = 0, timeout}) =>
          unexpectedConnection(),
      socketStartConnect: (_, _, {sourceAddress, sourcePort = 0}) =>
          unexpectedConnection(),
    );
    expect(attempts, 0);
    expect(checks, 3);
  });

  for (final recovery in [false, true]) {
    test(
      'US1 delayed ${recovery ? 'recover' : 'send'} is isolated from the destination',
      () async {
        // Align the first library with the existing command producer fixture.
        final ids = [2, 1, 3, 4, 5].iterator;
        host = ProfileCoordinator(
          root: root,
          clock: clock,
          generateId: () {
            if (!ids.moveNext()) throw StateError('exhausted');
            return RevisionId(f.id(ids.current));
          },
        );
        final source = (await create('a')).pair;
        await host.closeSession();
        host = local();
        final target = (await create('b')).pair;
        await host.closeSession();
        final db = sqlite3.open(path(source));
        f.value(producer.submit(db, 1));
        if (recovery)
          db.execute('UPDATE outbox SET refs_json=?', [
            '{"predecessor":"${f.id(900)}"}',
          ]);
        db.close();
        final started = Completer<void>(), finish = Completer<void>();
        var calls = 0;
        Future<void> delay(ProfilePair original) async {
          expect(original, source);
          calls++;
          if (!started.isCompleted) started.complete();
          await finish.future;
        }

        host = ProfileCoordinator(
          root: root,
          clock: clock,
          dispatchFor: (pair) => DispatchConfig([
            Subscription(
              id: 'delayed',
              versions: {
                'FixtureSaved': {1},
              },
              authorize: (scope, _) => scope.library == pair.library,
              ordered: recovery,
              recover: recovery ? (_) => delay(pair) : null,
              send: (_, _) async {
                await delay(pair);
                return Ok(true);
              },
            ),
          ]),
        );
        final a = f.value(await host.selectLibrary(source));
        await started.future;
        final idle = a.store.deliveriesIdle;
        final b = f.value(await host.switchProfile(a, target));
        finish.complete();
        await idle;
        await b.store.deliveriesIdle;
        final check = sqlite3.open(path(target));
        expect(check.select('SELECT * FROM consumer_delivery'), isEmpty);
        expect(check.select('SELECT * FROM outbox'), isEmpty);
        check.close();
        expect(calls, 1);
        final again = f.value(await host.switchProfile(b, source));
        await again.store.deliveriesIdle;
        expect(calls, 2);
      },
    );
  }

  test(
    'US3 damaged position is ignored while an authorized library stays usable',
    () async {
      host = local();
      final a = await create('a');
      f.value(await a.rememberBlock(block(a.pair, 1), OperationId('save')));
      await host.closeSession();
      final db = sqlite3.open(path(a.pair));
      db.execute('UPDATE navigation_state SET block_id=?', ['x' * 36]);
      db.close();
      final again = f.value(await host.reopenLast())!;
      expect(f.value(await again.resumeCandidate()), isNull);
      expect(again.entry, ProfileEntry.home);
    },
  );
}
