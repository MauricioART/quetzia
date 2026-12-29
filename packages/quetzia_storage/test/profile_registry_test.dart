import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_storage/src/recovery.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';
import 'package:quetzia_storage/src/dispatch.dart';

import 'command_probe.dart' as producer;
import 'migration_test.dart' as m;
import 'storage_test.dart' as f;

void main() {
  late Directory root;
  setUp(() {
    root = Directory.systemTemp.createTempSync('profiles');
    addTearDown(() => root.deleteSync(recursive: true));
  });
  test('creation preserves committed database after reader failure', () async {
    final failed = await observeOpening((point) {
      if (point == OpeningPoint.readerReady) throw StateError('reader');
    }, () => m.open(root, create: true));
    expect(failed, isA<Err>());
    expect(File(p.join(root.path, 'library.db')).existsSync(), isTrue);
    await f.value(await m.open(root)).close();
  });
  final bytes = [1, 2, 3];
  final seed = (
    id: 'course',
    version: 1,
    digest: sha256.convert(bytes).toString(),
  );
  final op = OperationId('first');
  test(
    'US1 empty account, normalized names, concurrent receipt and conflicts',
    () async {
      final c = ProfileCoordinator(root: root, clock: f.FixedClock());
      expect(f.value(await c.listProfiles()).profiles, isEmpty);
      expect(root.listSync(), isEmpty);
      expect(
        (await c.createProfile(op, '  ') as Err).code,
        ErrorCode.invalidInput,
      );
      final both = await Future.wait([
        c.createProfile(op, '  ../A '),
        c.createProfile(op, '../A'),
      ]);
      final receipt = f.value(both.first);
      expect(f.value(both.last), receipt);
      expect(c.session!.entry, ProfileEntry.addContent);
      expect(
        (await c.createProfile(op, 'other') as Err).code,
        ErrorCode.idempotencyConflict,
      );
      expect(
        (await c.createProfile(op, '../A', source: seed) as Err).code,
        ErrorCode.idempotencyConflict,
      );
      final catalog = f.value(await c.listProfiles());
      expect(catalog.profiles.single.name, '../A');
      expect(catalog.selected, receipt.pair);
      await c.closeSession();
      expect(f.value(await c.createProfile(op, '../A')), receipt);
      expect(c.session, isNull);
    },
  );
  test('US1 unavailable or corrupt installed content remains pending, then resumes once', () async {
    var attempts = 0;
    final c = ProfileCoordinator(
      root: root,
      clock: f.FixedClock(),
      loadSource: (source) async {
        attempts++;
        return attempts == 1 ? [0] : bytes;
      },
    );
    addTearDown(c.closeSession);
    expect(await c.createProfile(op, 'Ana', source: seed), isA<Err>());
    final catalog = f.value(await c.listProfiles());
    expect(catalog.profiles, isEmpty);
    expect(catalog.pending.single, op);
    final receipt = f.value(await c.resumeEnrollment(op));
    expect(receipt.source, seed);
    expect(c.session!.entry, ProfileEntry.chooseGoal);
    await c.closeSession();
    final other = ProfileCoordinator(root: root, clock: f.FixedClock());
    addTearDown(other.closeSession);
    final opened = f.value(await other.reopenLast())!;
    expect(opened.pair, receipt.pair);
    expect(opened.entry, ProfileEntry.chooseGoal);
    expect(attempts, 2);
  });
  test('US1 invalid registry cannot be reset over existing profiles', () async {
    final c = ProfileCoordinator(root: root, clock: f.FixedClock());
    f.value(await c.createProfile(op, 'First'));
    await c.closeSession();
    final registry = File(p.join(root.path, 'registry.db'));
    registry.renameSync(p.join(root.path, 'original'));
    expect(await c.createProfile(OperationId('other'), 'Second'), isA<Err>());
    expect(registry.existsSync(), isFalse);
    registry.createSync();
    expect(await c.listProfiles(), isA<Err>());
    expect(registry.lengthSync(), 0);
  });
  test('US1 future registry version is preserved', () async {
    final c = ProfileCoordinator(root: root, clock: f.FixedClock());
    f.value(await c.createProfile(op, 'First'));
    await c.closeSession();
    final db = sqlite3.open(p.join(root.path, 'registry.db'));
    addTearDown(db.close);
    db.userVersion = 9;
    expect((await c.listProfiles() as Err).details['reason'], 'future_schema');
    expect(db.userVersion, 9);
  });

  test('US1 desktop roots use the local account', () {
    String resolve(
      String system,
      Map<String, String> env, {
      Directory? support,
    }) => desktopProfileRoot(
      system: system,
      environment: env,
      applicationSupport: support,
    ).path;
    expect(
      resolve('windows', {'LOCALAPPDATA': root.path}),
      p.join(root.path, 'Nexo'),
    );
    expect(
      resolve('linux', {'XDG_DATA_HOME': root.path}),
      p.join(root.path, 'nexo'),
    );
    expect(
      resolve('linux', {'XDG_DATA_HOME': 'relative', 'HOME': root.path}),
      p.join(root.path, '.local', 'share', 'nexo'),
    );
    expect(resolve('macos', {}, support: root), p.join(root.path, 'Nexo'));
    expect(() => resolve('windows', {}), throwsA(OpeningIssue.directory));
  });
  test('US1 no access to account or unauthorized new pair', () async {
    final denied = ProfileCoordinator(
      root: root,
      clock: f.FixedClock(),
      accountAllowed: () => false,
    );
    expect(
      (await denied.createProfile(op, 'Private') as Err).code,
      ErrorCode.permissionDenied,
    );
    expect(root.listSync(), isEmpty);
    final limited = ProfileCoordinator(
      root: root,
      clock: f.FixedClock(),
      authorize: (_) => false,
    );
    expect(
      (await limited.createProfile(op, 'Private') as Err).code,
      ErrorCode.permissionDenied,
    );
    final catalog = ProfileCoordinator(root: root, clock: f.FixedClock());
    expect(f.value(await catalog.listProfiles()).pending, isEmpty);
  });
  test('US1 never initialize over a detached journal', () async {
    final journal = File(p.join(root.path, 'registry.db-journal'))
      ..writeAsStringSync('keep');
    final c = ProfileCoordinator(root: root, clock: f.FixedClock());
    addTearDown(c.closeSession);
    expect(await c.createProfile(op, 'Ana'), isA<Err>());
    expect(journal.readAsStringSync(), 'keep');
    expect(File(p.join(root.path, 'registry.db')).existsSync(), isFalse);
  });
  test('US1 no adoption of an existing stage even when empty', () async {
    final id = RevisionId(f.id(1));
    final c = ProfileCoordinator(
      root: root,
      clock: f.FixedClock(),
      generateId: () => id,
    );
    addTearDown(c.closeSession);
    final other = ProfileCoordinator(root: root, clock: f.FixedClock());
    f.value(await other.createProfile(OperationId('old'), 'Old'));
    await other.closeSession();
    final stage = Directory(p.join(root.path, 'staging', id.value))
      ..createSync();
    expect(await c.createProfile(op, 'Ana'), isA<Err>());
    expect(stage.existsSync(), isTrue);
    expect(stage.listSync(), isEmpty);
  });

  test(
    'US3 pending deliveries wait for activation and resume only once',
    () async {
      final ids = [2, 1, 9, 3, 4].iterator;
      final c = ProfileCoordinator(
        root: root,
        clock: f.FixedClock(),
        generateId: () {
          if (!ids.moveNext()) throw StateError('IDs exhausted');
          return RevisionId(f.id(ids.current));
        },
      );
      final receipt = f.value(await c.createProfile(op, 'A'));
      await c.closeSession();
      final db = sqlite3.open(
        p.join(
          root.path,
          'profiles',
          receipt.pair.profile.value,
          'libraries',
          receipt.pair.library.value,
          'library.db',
        ),
      );
      f.value(producer.submit(db, 1));
      db.close();
      var applied = 0;
      final dispatch = DispatchConfig([
        Subscription(
          id: 'consumer',
          versions: {
            'FixtureSaved': {1},
          },
          authorize: (scope, event) =>
              scope.library == receipt.pair.library &&
              scope.profile == receipt.pair.profile.value,
          apply: (_, tx) {
            applied++;
            return Ok(true);
          },
        ),
      ]);
      final host = ProfileCoordinator(
        root: root,
        clock: f.FixedClock(),
        dispatch: dispatch,
      );
      addTearDown(host.closeSession);
      final failure = await observeOpening((point) {
        if (point == OpeningPoint.profileActivating)
          throw StateError('interrupted');
      }, host.reopenLast);
      expect(failure, isA<Err>());
      expect(applied, 0);
      for (var i = 0; i < 2; i++) {
        final session = f.value(await host.reopenLast())!;
        await session.store.deliveriesIdle;
        expect(applied, 1);
        await host.closeSession();
      }
    },
  );
}
