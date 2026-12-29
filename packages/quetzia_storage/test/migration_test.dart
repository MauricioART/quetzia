import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_storage/src/schema_v1.dart' as v1;
import 'package:quetzia_storage/src/schema_v4.dart' as v4;
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import 'fixtures/v1_checksum.dart';

import 'package:quetzia_storage/src/schema_v3.dart' show commandSchema;

import 'command_probe.dart' show submit;

import 'package:quetzia_storage/src/policy_writer.dart';
import 'package:quetzia_storage/src/policy_metadata.dart' show PolicyRegistry;

import 'policy_metadata_test.dart' as policies;

import 'package:quetzia_storage/src/migrations.dart';

import 'storage_test.dart' as fixture;

Future<Result<LibraryStore>> open(
  Directory dir, {
  bool create = false,
  EntityId<Profile>? owner,
}) => LibraryStore.open(
  directory: dir,
  profile: owner ?? fixture.profile,
  library: fixture.library,
  learner: fixture.learner,
  actor: fixture.actor,
  clock: fixture.FixedClock(),
  create: create,
);
Database legacy(Directory dir) {
  final db = sqlite3.open(p.join(dir.path, 'library.db'));
  db.execute(v1.schema);
  db.execute('INSERT INTO library_scope VALUES(1,?,?)', [
    fixture.profile.value,
    fixture.library.value,
  ]);
  db.execute('INSERT INTO schema_migration VALUES(1,?,?,?)', [
    sha256.convert(utf8.encode(v1.schema)).toString(),
    fixture.stamp,
    '0.1.0',
  ]);
  db.userVersion = 1;
  fixture.seed(db);
  db.execute('INSERT INTO act_attempt_draft VALUES(?,?,?,?,?)', [
    fixture.id(5),
    fixture.id(40),
    2,
    'private-draft',
    fixture.stamp,
  ]);
  return db;
}

Map<String, List<Map<String, Object?>>> rows(Database db) {
  return {
    for (final row in db.select(
      "SELECT name FROM sqlite_schema WHERE type='table' ORDER BY name",
    ))
      row['name'] as String: db
          .select('SELECT * FROM "${row['name']}"')
          .map((r) => Map<String, Object?>.from(r))
          .toList(),
  };
}

void addV3(Database db) {
  applyPolicySchema(db, fixture.FixedClock().nowUtc());
  db.execute(commandSchema);
  db.execute('INSERT INTO schema_migration VALUES(3,?,?,?)', [
    scriptChecksum(commandSchema),
    fixture.stamp,
    '0.3.0',
  ]);
  db.userVersion = 3;
  fixture.value(submit(db, 4));
  db.execute('DELETE FROM outbox WHERE seq IN (2,4)');
}

void addV4(Database db) {
  addV3(db);
  db.execute(v4.deliverySchema);
  db.execute("INSERT INTO schema_migration VALUES(4,?,?,?)", [
    scriptChecksum(v4.deliverySchema),
    fixture.stamp,
    v4.storageAppVersion,
  ]);
  db.userVersion = 4;
  db.execute(
    "INSERT INTO consumer_delivery SELECT 'old',event_id,'done',1,NULL,NULL FROM outbox LIMIT 1",
  );
}

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('quetzia-migration');
    addTearDown(() => dir.deleteSync(recursive: true));
  });
  test(
    'v4 delivery and command receipts survive migration and reopen',
    () async {
      final db = legacy(dir);
      addV4(db);
      final before = rows(db);
      db.close();
      for (var i = 0; i < 2; i++) {
        final store = fixture.value(await open(dir));
        expect(store.migrationBackup != null, i == 0);
        await store.close();
        final upgraded = sqlite3.open(p.join(dir.path, 'library.db'));
        final after = rows(upgraded);
        upgraded.close();
        for (final name in before.keys.where((n) => n != 'schema_migration')) {
          expect(after[name], before[name], reason: name);
        }
        expect(after['schema_migration']!.take(4), before['schema_migration']);
        expect(after['navigation_state'], isEmpty);
      }
    },
  );
  test(
    'v3 receipts and sequence survive v5 without invented deliveries',
    () async {
      final db = legacy(dir);
      addV3(db);
      final before = rows(db);
      db.close();
      for (var i = 0; i < 2; i++) {
        final store = fixture.value(await open(dir));
        addTearDown(store.close);
        final current = sqlite3.open(p.join(dir.path, 'library.db'));
        addTearDown(current.close);
        expect(current.userVersion, 5);
        if (i == 0) {
          final backup = sqlite3.open(
            p.join(dir.path, store.migrationBackup!),
            mode: OpenMode.readOnly,
          );
          addTearDown(backup.close);
          expect(rows(backup), before);
        } else {
          expect(store.migrationBackup, isNull);
        }
        final after = rows(current);
        for (final name in before.keys.where((n) => n != 'schema_migration')) {
          expect(after[name], before[name], reason: name);
        }
        expect(after['schema_migration']!.take(3), before['schema_migration']);
        expect(after['consumer_delivery'], isEmpty);
        expect(fixture.value(submit(current, 4)), 4);
        if (i == 1) {
          fixture.value(submit(current, 1, start: 600, operation: 'new'));
          expect(
            current.select('SELECT max(seq) FROM outbox').single.values.single,
            5,
          );
        }
        await store.close();
      }
    },
  );
  test('v2 policies survive v5 and no history is fabricated', () async {
    final db = legacy(dir);
    applyPolicySchema(db, fixture.FixedClock().nowUtc());
    expect(db.userVersion, 2);
    adaptPolicies(
      db,
      [policies.metadata(200), policies.metadata(201, selector: '2.0')],
      fixture.FixedClock().nowUtc,
      registry: PolicyRegistry.production,
    );
    final before = rows(db);
    db.close();
    for (var i = 0; i < 2; i++) {
      final store = fixture.value(await open(dir));
      addTearDown(store.close);
      if (i == 0) {
        final copy = sqlite3.open(
          p.join(dir.path, store.migrationBackup!),
          mode: OpenMode.readOnly,
        );
        try {
          expect(copy.userVersion, 2);
          expect(rows(copy), before);
        } finally {
          copy.close();
        }
      } else {
        expect(store.migrationBackup, isNull);
      }
      await store.close();
      final current = sqlite3.open(p.join(dir.path, 'library.db'));
      try {
        expect(current.userVersion, 5);
        final after = rows(current);
        for (final name in before.keys.where((n) => n != 'schema_migration')) {
          expect(after[name], before[name], reason: name);
        }
        expect(after['command_result'], isEmpty);
        expect(after['outbox'], isEmpty);
      } finally {
        current.close();
      }
    }
  });
  test(
    'US1 actual A file migrates to v5 preserving every row and reopens',
    () async {
      final db = legacy(dir);
      final before = rows(db);
      db.close();
      final store = fixture.value(await open(dir));
      addTearDown(store.close);
      final migrated = sqlite3.open(p.join(dir.path, 'library.db'));
      addTearDown(migrated.close);
      expect(migrated.userVersion, 5);
      final after = rows(migrated);
      for (final name in before.keys.where((n) => n != 'schema_migration'))
        expect(after[name], before[name], reason: name);
      expect(
        after['schema_migration']!.first,
        before['schema_migration']!.single,
      );
      expect(after['schema_migration'], hasLength(5));
      expect(after['me_policy_revision'], isEmpty);
      expect(after['me_selector_resolution'], isEmpty);
      await store.close();
      final second = fixture.value(await open(dir));
      addTearDown(second.close);
      expect(rows(migrated), after);
    },
  );

  test(
    'US1 copy is v1, contains all committed data and is created only once',
    () async {
      final original = legacy(dir);
      original.execute('PRAGMA journal_mode=WAL');
      original.execute(
        "UPDATE act_attempt_draft SET payload_ref='committed-in-wal'",
      );
      final before = rows(original);
      original.close();
      final store = fixture.value(await open(dir));
      addTearDown(store.close);
      expect(store.migrationBackup, isNotNull);
      expect(p.isAbsolute(store.migrationBackup!), false);
      final copy = sqlite3.open(
        p.join(dir.path, store.migrationBackup!),
        mode: OpenMode.readOnly,
      );
      try {
        expect(copy.userVersion, 1);
        expect(rows(copy), before);
        expect(
          copy.select('PRAGMA integrity_check').single.values.single,
          'ok',
        );
      } finally {
        copy.close();
      }
      final paths = dir
          .listSync()
          .whereType<Directory>()
          .map((d) => d.path)
          .toList();
      await store.close();
      final again = fixture.value(await open(dir));
      addTearDown(again.close);
      expect(again.migrationBackup, isNull);
      expect(dir.listSync().whereType<Directory>().map((d) => d.path), paths);
    },
  );

  test(
    'US1 migration failure preserves v1 and verified backup for retry',
    () async {
      final old = legacy(dir);
      final before = rows(old);
      old.close();
      final failed = await LibraryStore.open(
        directory: dir,
        profile: fixture.profile,
        library: fixture.library,
        learner: fixture.learner,
        actor: fixture.actor,
        clock: fixture.FailingClock(),
      ) as Err;
      final backup = failed.details['backup'] as String;
      final copy = sqlite3.open(
        p.join(dir.path, backup),
        mode: OpenMode.readOnly,
      );
      expect(rows(copy), before);
      copy.close();
      final stillOld = sqlite3.open(p.join(dir.path, 'library.db'));
      expect(stillOld.userVersion, 1);
      expect(rows(stillOld), before);
      stillOld.close();
      final retry = fixture.value(await open(dir));
      await retry.close();
    },
  );

  test(
    'US1 invalid scope, history and catalog are rejected without migration',
    () async {
      final original = legacy(dir);
      final before = rows(original);
      expect(
        await open(dir, owner: EntityId<Profile>(fixture.id(99))),
        isA<Err>(),
      );
      expect(original.userVersion, 1);
      expect(rows(original), before);
      original.execute("UPDATE schema_migration SET checksum='wrong'");
      expect(await open(dir), isA<Err>());
      expect(original.userVersion, 1);
      original.execute('UPDATE schema_migration SET checksum=?', [
        sha256.convert(utf8.encode(v1.schema)).toString(),
      ]);
      original.execute('DROP INDEX attempts_by_learner');
      expect(await open(dir), isA<Err>());
      expect(original.userVersion, 1);
      expect(dir.listSync().whereType<Directory>(), isEmpty);
      original.close();
    },
  );

  test('US1 impossible backup directory leaves v1 untouched', () async {
    final db = legacy(dir);
    addTearDown(db.close);
    final before = rows(db);
    await expectLater(
      MigrationBackup().create(db, p.join(dir.path, 'missing', 'library.db')),
      throwsA(isA<FileSystemException>()),
    );
    expect(rows(db), before);
    expect(db.userVersion, 1);
  });
  test(
    'US1 fresh and migrated catalogs match; historic checksum stays frozen',
    () async {
      expect(scriptChecksum(v1.schema), historicChecksum);
      final old = legacy(dir);
      old.close();
      final migrated = fixture.value(await open(dir));
      addTearDown(migrated.close);
      final child = dir.createTempSync();
      final fresh = fixture.value(await open(child, create: true));
      addTearDown(fresh.close);
      final left = sqlite3.open(p.join(dir.path, 'library.db'));
      final right = sqlite3.open(p.join(child.path, 'library.db'));
      try {
        final sql =
            "SELECT type,name,tbl_name,sql FROM sqlite_schema ORDER BY name";
        expect(
          left.select(sql).map((r) => r.values.toList()).toList(),
          right.select(sql).map((r) => r.values.toList()).toList(),
        );
      } finally {
        left.close();
        right.close();
      }
    },
  );
}
