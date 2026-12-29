part of '../quetzia_storage.dart';

const _registrySchema = '''
CREATE TABLE profile(
 profile_id TEXT PRIMARY KEY,
 display_name TEXT NOT NULL CHECK(length(trim(display_name))>0),
 learner_id TEXT NOT NULL UNIQUE,
 actor_id TEXT NOT NULL UNIQUE CHECK(length(trim(actor_id))>0),
 state TEXT NOT NULL CHECK(state IN ('preparing','ready'))
) STRICT;
CREATE TABLE library(
 library_id TEXT PRIMARY KEY,
 profile_id TEXT NOT NULL REFERENCES profile(profile_id),
 state TEXT NOT NULL CHECK(state IN ('preparing','ready')),
 source_id TEXT, source_version INTEGER, digest TEXT,
 UNIQUE(profile_id,library_id),
 CHECK((source_id IS NULL AND source_version IS NULL AND digest IS NULL)
 OR (source_id IS NOT NULL AND length(trim(source_id))>0
 AND source_version IS NOT NULL AND source_version>0 AND digest IS NOT NULL AND length(digest)=64))
) STRICT;
CREATE TABLE enrollment(
 operation_id TEXT PRIMARY KEY CHECK(length(trim(operation_id))>0),
 request_version INTEGER NOT NULL CHECK(request_version=1),
 profile_id TEXT NOT NULL, library_id TEXT NOT NULL UNIQUE,
 stage_id TEXT NOT NULL UNIQUE,
 phase TEXT NOT NULL CHECK(phase IN ('reserved','prepared','ready')),
 FOREIGN KEY(profile_id,library_id) REFERENCES library(profile_id,library_id)
) STRICT;
CREATE TABLE selection(
 slot INTEGER PRIMARY KEY CHECK(slot=1),
 profile_id TEXT NOT NULL,library_id TEXT NOT NULL,
 FOREIGN KEY(profile_id,library_id) REFERENCES library(profile_id,library_id)
) STRICT;
CREATE TABLE registry_history(version INTEGER PRIMARY KEY,checksum TEXT NOT NULL) STRICT;
''';

String _uuidText(Object? raw) {
  final value = raw as String;
  if (RevisionId(value).value != value) throw OpeningIssue.invalidLibrary;
  return value;
}

const _entries = '''
 SELECT e.*,p.learner_id,p.actor_id,p.display_name,p.state AS profile_state,
 l.state AS library_state,l.source_id,l.source_version,l.digest
 FROM enrollment e JOIN profile p USING(profile_id)
 JOIN library l USING(profile_id,library_id)
''';

final class _Enrollment {
  _Enrollment(Row row)
    : operation = OperationId(row['operation_id'] as String),
      pair = (
        profile: EntityId<Profile>(_uuidText(row['profile_id'])),
        library: LibraryId(_uuidText(row['library_id'])),
      ),
      name = row['display_name'] as String,
      learner = LearnerId(_uuidText(row['learner_id'])),
      actor = ActorId(row['actor_id'] as String),
      stage = _uuidText(row['stage_id']),
      phase = row['phase'] as String,
      source = row['source_id'] == null
          ? null
          : (
              id: row['source_id'] as String,
              version: row['source_version'] as int,
              digest: row['digest'] as String,
            ) {
    final state = ready ? 'ready' : 'preparing';
    if (row['profile_state'] != state ||
        row['library_state'] != state ||
        name.trim() != name ||
        !_validSource(source))
      throw OpeningIssue.invalidLibrary;
  }
  final OperationId operation;
  final ProfilePair pair;
  final String name, stage, phase;
  final ActorId actor;
  final LearnerId learner;
  final InstalledSource? source;
  bool get ready => phase == 'ready';
  ProfileReceipt get receipt => (pair: pair, source: source, version: 1);
}

final class _ProfileRegistry {
  _ProfileRegistry(this.db);
  final Database db;

  static void initialize(_LibraryPaths paths) {
    if (paths.hasMaterial) throw OpeningIssue.uncertain;
    final temp = paths.root.createTempSync('.catalog-');
    final file = File(p.join(temp.path, 'registry.db'));
    final db = sqlite3.open(file.path);
    try {
      db.execute('PRAGMA synchronous=FULL');
      _transaction(db, () {
        db.execute(_registrySchema);
        db.execute('INSERT INTO registry_history VALUES(1,?)', [
          scriptChecksum(_registrySchema),
        ]);
        db.userVersion = 1;
      });
      _ProfileRegistry(db)._validate();
    } finally {
      db.close();
    }
    _checkDatabase(paths.registry);
    if (File(paths.registry).existsSync()) throw OpeningIssue.uncertain;
    checkpoint(OpeningPoint.catalogPrepared);
    file.renameSync(paths.registry);
    checkpoint(OpeningPoint.catalogPublished);
    temp.deleteSync();
  }

  static _ProfileRegistry open(_LibraryPaths paths, {required bool readOnly}) {
    _checkDatabase(paths.registry);
    final db = sqlite3.open(
      paths.registry,
      mode: readOnly ? OpenMode.readOnly : OpenMode.readWrite,
    );
    try {
      db.execute('PRAGMA foreign_keys=ON');
      if (readOnly) {
        // Hold one committed snapshot through validation and enumeration.
        db.execute('BEGIN');
      } else {
        db.execute('PRAGMA synchronous=FULL');
      }
      final registry = _ProfileRegistry(db);
      registry._validate();
      return registry;
    } catch (_) {
      db.close();
      rethrow;
    }
  }

  void _validate() {
    if (db.userVersion > 1) throw OpeningIssue.futureSchema;
    if (db.userVersion != 1) throw OpeningIssue.invalidLibrary;
    final expected = sqlite3.openInMemory();
    try {
      expected.execute(_registrySchema);
      const sql =
          "SELECT sql FROM sqlite_schema WHERE name NOT LIKE 'sqlite_%' ORDER BY name";
      final actual = db.select(sql);
      final catalog = expected.select(sql);
      if (actual.length != catalog.length) throw OpeningIssue.invalidLibrary;
      for (var i = 0; i < catalog.length; i++) {
        if (actual[i]['sql'] != catalog[i]['sql'])
          throw OpeningIssue.invalidLibrary;
      }
    } finally {
      expected.close();
    }
    validateIntegrity(db);
    final history = db.select('SELECT * FROM registry_history').single;
    if (history['version'] != 1 ||
        history['checksum'] != scriptChecksum(_registrySchema))
      throw OpeningIssue.invalidLibrary;
    if (db.select(
      '''SELECT 1 FROM profile p LEFT JOIN library l USING(profile_id)
 LEFT JOIN enrollment e USING(profile_id,library_id)
 LEFT JOIN selection s USING(profile_id,library_id)
 WHERE e.operation_id IS NULL OR (s.slot IS NOT NULL AND e.phase!='ready') LIMIT 1''',
    ).isNotEmpty)
      throw OpeningIssue.invalidLibrary;
    for (final row in db.select(_entries)) {
      _Enrollment(row);
    }
  }

  Iterable<_Enrollment> get entries => db
      .select('$_entries ORDER BY p.display_name,e.profile_id,e.library_id')
      .map(_Enrollment.new);
  _Enrollment? find(OperationId op) {
    final row = db.select('$_entries WHERE operation_id=?', [
      op.value,
    ]).firstOrNull;
    return row == null ? null : _Enrollment(row);
  }

  ProfilePair? get selected {
    final row = db.select('SELECT * FROM selection').firstOrNull;
    if (row == null) return null;
    return (
      profile: EntityId<Profile>(_uuidText(row['profile_id'])),
      library: LibraryId(_uuidText(row['library_id'])),
    );
  }

  _Enrollment reserve(
    OperationId op,
    String name,
    InstalledSource? source,
    ProfilePair pair,
    String stage,
    String Function() nextId,
  ) {
    final profile = pair.profile.value, library = pair.library.value;
    _transaction(db, () {
      db.execute("INSERT INTO profile VALUES(?,?,?,?,'preparing')", [
        profile,
        name,
        nextId(),
        nextId(),
      ]);
      db.execute("INSERT INTO library VALUES(?,?,'preparing',?,?,?)", [
        library,
        profile,
        source?.id,
        source?.version,
        source?.digest,
      ]);
      db.execute("INSERT INTO enrollment VALUES(?,1,?,?,?,'reserved')", [
        op.value,
        profile,
        library,
        stage,
      ]);
      checkpoint(OpeningPoint.profileReserving);
    });
    return find(op)!;
  }

  _Enrollment replaceStage(_Enrollment intent, String next) {
    db.execute(
      "UPDATE enrollment SET stage_id=? WHERE operation_id=? AND phase='reserved'",
      [next, intent.operation.value],
    );
    return find(intent.operation)!;
  }

  _Enrollment prepared(_Enrollment intent) {
    db.execute(
      "UPDATE enrollment SET phase='prepared' WHERE operation_id=? AND phase='reserved'",
      [intent.operation.value],
    );
    return find(intent.operation)!;
  }

  void activate(_Enrollment intent) {
    final pair = intent.pair;
    _transaction(db, () {
      if (!intent.ready) {
        if (intent.phase != 'prepared') throw OpeningIssue.uncertain;
        db.execute("UPDATE profile SET state='ready' WHERE profile_id=?", [
          pair.profile.value,
        ]);
        db.execute("UPDATE library SET state='ready' WHERE library_id=?", [
          pair.library.value,
        ]);
        db.execute("UPDATE enrollment SET phase='ready' WHERE operation_id=?", [
          intent.operation.value,
        ]);
      }
      db.execute('INSERT OR REPLACE INTO selection VALUES(1,?,?)', [
        pair.profile.value,
        pair.library.value,
      ]);
      checkpoint(OpeningPoint.profileActivating);
    });
  }
}
