@Timeout(Duration(minutes: 3))
library;

import 'dart:io';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_storage/src/recovery.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import 'migration_test.dart' as m;
import 'storage_test.dart' as f;

void main() {
  late Directory root;
  late ProfileCoordinator c;
  final op = OperationId('new');
  late String probe;
  setUpAll(() async {
    // One native bundle per suite keeps SQLite available across abrupt exits.
    final output = Directory.systemTemp.createTempSync('profile-probe-');
    addTearDown(() => output.deleteSync(recursive: true));
    final dart = p.join(
      p.dirname(Platform.resolvedExecutable),
      Platform.isWindows ? 'dart.exe' : 'dart',
    );
    final build = await Process.run(dart, [
      '--suppress-analytics',
      'build',
      'cli',
      '-t',
      'test/profile_probe.dart',
      '-o',
      output.path,
    ]);
    expect(build.exitCode, 0, reason: '${build.stderr} ${build.stdout}');
    probe = p.join(
      output.path,
      'bundle',
      'bin',
      Platform.isWindows ? 'profile_probe.exe' : 'profile_probe',
    );
  });
  setUp(() {
    root = Directory.systemTemp.createTempSync('lifecycle');
    addTearDown(() => root.deleteSync(recursive: true));
    c = ProfileCoordinator(root: root, clock: f.FixedClock());
    addTearDown(c.closeSession);
  });
  Directory location(ProfilePair pair) => Directory(
    p.join(
      root.path,
      'profiles',
      pair.profile.value,
      'libraries',
      pair.library.value,
    ),
  );
  Future<void> child(String mode, int code) async {
    final result = await Process.run(probe, [root.path, mode]);
    expect(result.exitCode, code, reason: result.stderr.toString());
  }

  for (final mode in ['visitBefore', 'visitAfter']) {
    test('navigation survives process exit at $mode', () async {
      final owner = ProfileCoordinator(
        root: root,
        clock: f.FixedClock(),
        blockAccess: (_, _) => true,
        resolveEntry: (_, _) async => ProfileEntry.home,
      );
      addTearDown(owner.closeSession);
      final pair = f.value(await owner.createProfile(op, 'A')).pair;
      NavigationBlock block(int n) => (
        pair: pair,
        id: EntityId<StudyBlock>(f.id(n)),
        sourceRevision: RevisionId(f.id(8)),
      );
      final previous = f.value(
        await owner.session!.rememberBlock(block(1), OperationId('visit1')),
      );
      await owner.closeSession();
      await child(mode, 83);
      for (var i = 0; i < 2; i++) {
        final session = f.value(await owner.reopenLast())!;
        final candidate = f.value(await session.resumeCandidate())!;
        expect(
          f.value(await session.openCandidate(candidate)),
          block(mode == 'visitAfter' ? 2 : 1),
        );
        await owner.closeSession();
      }
      final session = f.value(await owner.reopenLast())!;
      final revision = f.value(
        await session.rememberBlock(
          block(2),
          OperationId('visit2'),
          expected: previous,
        ),
      );
      expect(f.value(await session.positionRevision()), revision);
      await owner.closeSession();
      final db = sqlite3.open(p.join(location(pair).path, 'library.db'));
      addTearDown(db.close);
      expect(db.select('SELECT * FROM command_result'), hasLength(2));
      expect(db.select('SELECT * FROM navigation_state'), hasLength(1));
    });
  }
  for (final cut in [
    'catalogPrepared',
    'catalogPublished',
    'profileReserving',
  ]) {
    test('US2 bootstrap interruption at $cut', () async {
      if (cut == 'catalogPrepared') {
        final process = await Process.start(probe, [root.path, cut]);
        final errors = process.stderr.transform(utf8.decoder).join();
        final ready = process.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .contains('reserved');
        try {
          if (!await ready) fail(await errors);
          expect(
            (await c.createProfile(op, 'New') as Err).details['reason'],
            'in_use',
          );
          expect(File(p.join(root.path, 'registry.db')).existsSync(), isFalse);
        } finally {
          await process.stdin.close();
          expect(await process.exitCode, 81);
        }
      } else {
        await child(cut, 81);
      }
      final catalog = f.value(await c.listProfiles());
      expect(catalog.profiles, isEmpty);
      expect(catalog.pending, isEmpty);
      f.value(await c.createProfile(op, 'New'));
      expect(f.value(await c.listProfiles()).profiles, hasLength(1));
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
  for (final cut in [
    'profileReserved',
    'writer',
    'deliveriesApplied',
    'readerReady',
    'profileInstalled',
    'profilePrepared',
    'profilePromoted',
    'profileActivating',
    'profileActivated',
  ]) {
    test('US2 process exits at $cut', () async {
      final first = f.value(
        await c.createProfile(OperationId('original'), 'First'),
      );
      await c.closeSession();
      await child(cut, 81);
      final before = f.value(await c.listProfiles());
      if (cut == 'profileActivated') {
        expect(before.profiles, hasLength(2));
      } else {
        expect(before.profiles.single.pair, first.pair);
        expect(before.selected, first.pair);
        expect(before.pending.single, op);
      }
      // The parent has no installer. A second load after profileInstalled would fail.
      final receipt = f.value(await c.resumeEnrollment(op));
      if (cut == 'profileInstalled') expect(receipt.source!.version, 1);
      await c.closeSession();
      for (var i = 0; i < 2; i++) {
        expect(f.value(await c.reopenLast())!.pair, receipt.pair);
        await c.closeSession();
        expect(f.value(await c.resumeEnrollment(op)), receipt);
        expect(c.session, isNull);
      }
      expect(f.value(await c.listProfiles()).profiles, hasLength(2));
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  test('US2 ambiguous prepared and final directories are preserved', () async {
    final failed = await observeOpening((point) {
      if (point == OpeningPoint.profilePrepared) throw StateError('cut');
    }, () => c.createProfile(op, 'A'));
    expect(failed, isA<Err>());
    final db = sqlite3.open(p.join(root.path, 'registry.db'));
    final row = db.select('SELECT * FROM enrollment').single;
    db.close();
    final dest = Directory(
      p.join(
        root.path,
        'profiles',
        row['profile_id'] as String,
        'libraries',
        row['library_id'] as String,
      ),
    )..createSync(recursive: true);
    final sentinel = File(p.join(dest.path, 'sentinel'))
      ..writeAsStringSync('intact');
    expect(await c.resumeEnrollment(op), isA<Err>());
    expect(sentinel.readAsStringSync(), 'intact');
    expect(f.value(await c.listProfiles()).pending.single, op);
  });
  test(
    'US3 two homonyms, no preference change on replay, denial or missing file',
    () async {
      final a = f.value(await c.createProfile(OperationId('a'), 'Same'));
      expect(
        (await c.createProfile(op, 'Same') as Err).code,
        ErrorCode.invalidState,
      );
      await c.closeSession();
      final b = f.value(await c.createProfile(op, 'Same'));
      await c.closeSession();
      expect(
        f.value(await c.listProfiles()).profiles.map((x) => x.label).toSet(),
        hasLength(2),
      );
      expect(f.value(await c.resumeEnrollment(OperationId('a'))), a);
      expect(f.value(await c.reopenLast())!.pair, b.pair);
      await c.closeSession();
      final bad = (profile: a.pair.profile, library: b.pair.library);
      final err = await c.selectLibrary(bad) as Err;
      expect(err.code, ErrorCode.permissionDenied);
      final revoked = ProfileCoordinator(
        root: root,
        clock: f.FixedClock(),
        authorize: (pair) => pair != b.pair,
      );
      expect((await revoked.reopenLast() as Err).code, err.code);
      expect(
        f.value(await revoked.listProfiles()).profiles.single.pair,
        a.pair,
      );
      File(p.join(location(a.pair).path, 'library.db'))
          .renameSync(p.join(root.path, 'saved'));
      expect(await c.selectLibrary(a.pair), isA<Err>());
      expect(
        File(p.join(location(a.pair).path, 'library.db')).existsSync(),
        isFalse,
      );
      expect(f.value(await c.listProfiles()).selected, b.pair);
    },
  );
  test('US3 same library cannot be opened by another process', () async {
    final receipt = f.value(await c.createProfile(op, 'Local'));
    final catalog = File(p.join(root.path, 'registry.db'));
    final prior = catalog.readAsBytesSync();
    await child('occupied', 80);
    expect(catalog.readAsBytesSync(), prior);
    await Future.wait([c.closeSession(), c.closeSession()]);
    // The second instance can now acquire the lock. Its abrupt exit releases it.
    await child('exitWhileOpen', 82);
    expect(f.value(await c.reopenLast())!.pair, receipt.pair);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('US2 source unavailable, disk failure and content corruption preserve prior selection', () async {
    final before = f.value(await c.createProfile(OperationId('first'), 'Old'));
    await c.closeSession();
    final bytes = [7, 8];
    final seed = (
      id: 'data',
      version: 3,
      digest: sha256.convert(bytes).toString(),
    );
    expect(
      (await c.createProfile(
        op,
        'Private',
        source: seed,
      ) as Err).details['reason'],
      'missing',
    );
    final install = ProfileCoordinator(
      root: root,
      clock: f.FixedClock(),
      loadSource: (_) async => bytes,
    );
    addTearDown(install.closeSession);
    final failure = await observeOpening((point) {
      if (point == OpeningPoint.profileActivating)
        throw FileSystemException('no space', root.path);
    }, () => install.resumeEnrollment(op)) as Err;
    expect(failure.details['reason'], 'filesystem');
    expect('${failure.details} ${failure.message}', isNot(contains(root.path)));
    expect(f.value(await c.listProfiles()).selected, before.pair);
    expect(install.session, isNull);
    final receipt = f.value(await c.resumeEnrollment(op));
    await c.closeSession();
    f.value(await c.selectLibrary(before.pair));
    await c.closeSession();
    final data = File(p.join(location(receipt.pair).path, 'initial.data'))
      ..writeAsBytesSync([6]);
    expect(
      (await c.selectLibrary(receipt.pair) as Err).details['reason'],
      'invalid_library',
    );
    expect(data.readAsBytesSync(), [6]);
    expect(f.value(await c.listProfiles()).selected, before.pair);
  });
  test(
    'US2 neither prepared nor promoted directory may be silently recreated',
    () async {
      await observeOpening((point) {
        if (point == OpeningPoint.profilePrepared) throw StateError('cut');
      }, () => c.createProfile(op, 'A'));
      final staging = Directory(p.join(root.path, 'staging'));
      staging.listSync().single.renameSync(p.join(root.path, 'saved'));
      expect(
        (await c.resumeEnrollment(op) as Err).details['reason'],
        'recovery_required',
      );
      expect(staging.listSync(), isEmpty);
      expect(f.value(await c.listProfiles()).profiles, isEmpty);
    },
  );
  test(
    'US3 revoked during entry resolution closes store without publishing',
    () async {
      final a = f.value(await c.createProfile(OperationId('a'), 'Private'));
      final initial = c.session!.context;
      await c.closeSession();
      final b = f.value(await c.createProfile(op, 'B'));
      await c.closeSession();
      var allowed = true;
      var queries = 0;
      final second = ProfileCoordinator(
        root: root,
        clock: f.FixedClock(),
        authorize: (_) => allowed,
        resolveEntry: (_, source) async {
          queries++;
          allowed = false;
          return ProfileEntry.home;
        },
      );
      final denied = await second.selectLibrary(a.pair) as Err;
      expect(denied.code, ErrorCode.permissionDenied);
      expect(second.session, isNull);
      expect(await second.reopenLast(), isA<Err>());
      expect(queries, 1);
      expect(f.value(await c.listProfiles()).selected, b.pair);
      final opened = f.value(await c.selectLibrary(a.pair));
      expect(opened.context.learnerId, initial.learnerId);
      expect(opened.context.libraryId, a.pair.library);
      await c.closeSession();
      final fresh = ProfileCoordinator(
        root: root,
        clock: f.FixedClock(),
        resolveEntry: (_, source) async => ProfileEntry.home,
      );
      addTearDown(fresh.closeSession);
      expect(f.value(await fresh.reopenLast())!.entry, ProfileEntry.home);
    },
  );
  test(
    'US3 redirected profile directories are rejected before opening',
    () async {
      final a = f.value(await c.createProfile(op, 'Private'));
      await c.closeSession();
      final dir = location(a.pair);
      final private = dir.renameSync(p.join(root.path, 'redirected'));
      if (Platform.isWindows) {
        // A directory junction works under a standard Windows account.
        final link = await Process.run(
          'powershell.exe',
          [
            '-NoProfile',
            '-NonInteractive',
            '-Command',
            r'New-Item -ItemType Junction -Path $env:PROFILE_LINK -Target $env:PROFILE_TARGET -ErrorAction Stop',
          ],
          environment: {
            'PROFILE_LINK': dir.path,
            'PROFILE_TARGET': private.path,
          },
        );
        expect(link.exitCode, 0, reason: link.stderr.toString());
      } else {
        Link(dir.path).createSync(private.path);
      }
      final seen = <OpeningPoint>[];
      final denied = await observeOpening(seen.add, c.reopenLast) as Err;
      expect(denied.details['reason'], 'directory');
      expect(seen, isEmpty);
      expect('${denied.message} ${denied.details}', isNot(contains('Private')));
    },
  );
  test(
    'US3 migrate a scoped v1 library and refuse a future file before writing',
    () async {
      final ids = [2, 1, 9, 3, 4].iterator;
      final owner = ProfileCoordinator(
        root: root,
        clock: f.FixedClock(),
        generateId: () {
          if (!ids.moveNext()) throw StateError('IDs exhausted');
          return RevisionId(f.id(ids.current));
        },
      );
      final receipt = f.value(await owner.createProfile(op, 'A'));
      await owner.closeSession();
      final dir = location(receipt.pair);
      final dbFile = File(p.join(dir.path, 'library.db'));
      dbFile.renameSync(p.join(root.path, 'original'));
      m.legacy(dir).close();
      expect(f.value(await c.reopenLast())!.pair, receipt.pair);
      await c.closeSession();
      final db = sqlite3.open(dbFile.path);
      expect(db.select('SELECT * FROM act_attempt_draft'), isNotEmpty);
      db.userVersion = 999;
      db.close();
      final seen = <OpeningPoint>[];
      final future = await observeOpening(seen.add, c.reopenLast) as Err;
      expect(future.details['reason'], 'future_schema');
      expect(seen, isNot(contains(OpeningPoint.writer)));
    },
  );
}
