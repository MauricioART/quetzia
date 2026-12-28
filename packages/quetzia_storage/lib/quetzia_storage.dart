import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart'
    show QueryExecutorUser, QueryExecutor, OpeningDetails;
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:sqlite3/sqlite3.dart';

import 'src/schema_v1.dart';
import 'src/schema_v2.dart';
import 'src/migrations.dart';
import 'src/policy_metadata.dart';
import 'src/policy_writer.dart';
export 'src/policy_metadata.dart'
    show Policy, PolicyMetadata, PolicyResolution, PolicyStatus;
part 'src/policy_repository.dart';

abstract final class Profile {}

abstract final class Attempt {}

abstract final class Goal {}

abstract final class Need {}

typedef StudyQuery = ({
  EntityId<Attempt> submitted,
  EntityId<Attempt> draft,
  String purpose,
  EntityId<Goal> goal,
  EntityId<Need> need,
});

/// payload is an opaque private reference supplied by the activity owner.
typedef DraftInput = ({EntityId<Attempt> attempt, String payload});
typedef Draft = ({
  RevisionId revision,
  int version,
  String payload,
  DateTime updatedAt,
});
typedef StudyState = ({
  String? submission,
  String? decision,
  RevisionId? decisionRevision,
  Draft? draft,
  bool? consent,
  RevisionId? consentRevision,
  int omissions,
});

final _checksum = scriptChecksum(schema);

RevisionId _revision() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((n) => n.toRadixString(16).padLeft(2, '0')).join();
  return RevisionId(
    '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}',
  );
}

Err<T> _failure<T>(String reason, {bool retryable = false}) => Err(
  ErrorCode.storageError,
  'Library storage unavailable',
  details: {'reason': reason, 'retryable': retryable},
);

T _transaction<T>(Database db, T Function() work) {
  db.execute('BEGIN IMMEDIATE');
  try {
    final result = work();
    db.execute('COMMIT');
    return result;
  } catch (_) {
    if (!db.autocommit) db.execute('ROLLBACK');
    rethrow;
  }
}

final class _Reader implements QueryExecutorUser {
  @override
  int get schemaVersion => currentSchemaVersion;
  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
  static Future<void> configure(QueryExecutor executor) async {
    await executor.runCustom('PRAGMA query_only=ON');
    await executor.runCustom('PRAGMA foreign_keys=ON');
    for (final option in ['query_only', 'foreign_keys']) {
      if ((await executor.runSelect(
            'PRAGMA $option',
            [],
          )).single.values.single !=
          1) {
        throw StateError('Invalid reader configuration');
      }
    }
  }
}

final class LibraryStore
    implements
        ReadPort<StudyQuery, StudyState, EntityId<Profile>>,
        DurableCommandPort<DraftInput, Draft, CommandMeta> {
  LibraryStore._(
    this._path,
    this._lock,
    this._writer,
    this._reader,
    this._profile,
    this._library,
    this._learner,
    this._actor,
    this._clock,
    this.migrationBackup,
  );
  // The application coordinator owns all opens in a single Dart isolate.
  static final _reserved = <String>{};
  final String _path;
  final RandomAccessFile _lock;
  final Database _writer;
  final NativeDatabase _reader;
  final EntityId<Profile> _profile;
  final LibraryId _library;
  final LearnerId _learner;
  final ActorId _actor;
  final Clock _clock;

  /// Relative name of the verified pre-migration copy, when this open upgraded v1.
  final String? migrationBackup;
  Future<void> _writes = Future.value();
  Future<void>? _closing;
  final _reads = <Future<Object?>>{};
  late final PolicyPorts policies = PolicyPorts._(this);
  int _generation = 0;
  StudyQuery? _cachedQuery;
  ReadSnapshot<StudyState>? _cached;

  /// The caller supplies an authorized scope and an existing library directory.
  static Future<Result<LibraryStore>> open({
    required Directory directory,
    required EntityId<Profile> profile,
    required LibraryId library,
    required LearnerId learner,
    required ActorId actor,
    required Clock clock,
    bool create = false,
    int busyTimeoutMs = 1000,
  }) async {
    if (busyTimeoutMs < 0 || busyTimeoutMs > 60000)
      return Err(ErrorCode.invalidInput, 'Invalid busy timeout');
    final String path;
    try {
      path = p.join(directory.resolveSymbolicLinksSync(), 'library.db');
    } on FileSystemException {
      return _failure('directory');
    }
    if (!_reserved.add(path)) return _failure('in_use', retryable: true);
    RandomAccessFile? lock;
    Database? db;
    NativeDatabase? reader;
    var opened = false;
    File? unfinished;
    final backup = MigrationBackup();
    try {
      final file = File(path);
      if (!create && !file.existsSync()) return _failure('missing');
      lock = File('$path.lock').openSync(mode: FileMode.append);
      try {
        lock.lockSync(FileLock.exclusive);
      } on FileSystemException {
        return _failure('in_use', retryable: true);
      }
      if (create && file.existsSync())
        return Err(ErrorCode.invalidState, 'Library already exists');
      if (create) {
        // Reserve a new file exclusively so a failed initialization can only
        // discard the empty library created by this call.
        file.createSync(exclusive: true);
        unfinished = file;
      }
      db = sqlite3.open(path, mode: OpenMode.readWrite);
      final writer = db;
      writer.execute('PRAGMA busy_timeout=$busyTimeoutMs');
      if (!create) {
        validateSchema(writer);
        final scope = writer
            .select(
              'SELECT profile_id,library_id FROM library_scope WHERE slot=1',
            )
            .single;
        if (scope['profile_id'] != profile.value ||
            scope['library_id'] != library.value)
          return Err(ErrorCode.incompatibleContext, 'Library scope mismatch');
      }
      writer.execute('PRAGMA foreign_keys=ON');
      writer.execute('PRAGMA synchronous=FULL');
      if (writer.select('PRAGMA journal_mode=WAL').single.values.single !=
              'wal' ||
          writer.select('PRAGMA foreign_keys').single.values.single != 1 ||
          writer.select('PRAGMA synchronous').single.values.single != 2)
        return _failure('configuration');
      if (create) {
        _transaction(writer, () {
          writer.execute(schema);
          writer.execute('INSERT INTO library_scope VALUES(1,?,?)', [
            profile.value,
            library.value,
          ]);
          writer.execute('INSERT INTO schema_migration VALUES(1,?,?,?)', [
            _checksum,
            utcStamp(clock.nowUtc()),
            storageAppVersion,
          ]);
          writer.userVersion = 1;
          applyPolicySchema(writer, clock.nowUtc());
        });
      }
      if (!create && writer.userVersion == 1) {
        await backup.create(writer, path);
        _transaction(writer, () => applyPolicySchema(writer, clock.nowUtc()));
      }
      reader = NativeDatabase.opened(
        sqlite3.open(path, mode: OpenMode.readOnly),
      );
      await reader.ensureOpen(_Reader());
      await _Reader.configure(reader);
      opened = true;
      return Ok(
        LibraryStore._(
          path,
          lock,
          writer,
          reader,
          profile,
          library,
          learner,
          actor,
          clock,
          backup.reference,
        ),
      );
    } on SqliteException catch (e) {
      final error = _sqlFailure<LibraryStore>(e);
      return Err(
        error.code,
        error.message,
        details: {
          ...error.details,
          if (backup.reference != null) 'backup': backup.reference,
          if (backup.reference != null) 'backupVerified': backup.verified,
        },
      );
    } on FileSystemException {
      return Err(
        ErrorCode.storageError,
        'Library storage unavailable',
        details: {
          'reason': 'filesystem',
          if (backup.reference != null) 'backup': backup.reference,
          if (backup.reference != null) 'backupVerified': backup.verified,
        },
      );
    } on StateError {
      return Err(
        ErrorCode.storageError,
        'Library configuration unavailable',
        details: {
          'reason': 'configuration',
          if (backup.reference != null) 'backup': backup.reference,
          if (backup.reference != null) 'backupVerified': backup.verified,
        },
      );
    } finally {
      if (!opened) {
        try {
          await reader?.close();
        } finally {
          _release(path, db, lock, unfinished);
        }
      }
    }
  }

  static Err<T> _sqlFailure<T>(SqliteException error) {
    if (error.resultCode == 5) return _failure('busy', retryable: true);
    return _failure('sqlite');
  }

  static void _release(
    String path,
    Database? db,
    RandomAccessFile? lock, [
    File? unfinished,
  ]) {
    try {
      db?.close();
      unfinished?.deleteSync();
    } finally {
      try {
        lock?.closeSync();
      } finally {
        _reserved.remove(path);
      }
    }
  }

  Future<void> close() => _closing ??= _finish();
  Future<void> _finish() async {
    discard();
    try {
      await _writes;
      await Future.wait(_reads.toList());
    } finally {
      try {
        await _reader.close();
      } finally {
        _release(_path, _writer, _lock);
      }
    }
  }

  void discard() {
    _generation++;
    _cachedQuery = null;
    _cached = null;
  }

  @override
  Future<Result<Draft>> execute(DraftInput request, CommandMeta meta) {
    return _write(meta, () {
      if (request.payload.trim().isEmpty)
        return Err(ErrorCode.invalidInput, 'Missing private reference');
      return _save(request, meta);
    });
  }

  Future<Result<T>> _write<T>(CommandMeta meta, Result<T> Function() work) {
    if (_closing != null) return Future.value(_failure('closed'));
    final next = _writes.then((_) {
      try {
        if (meta.libraryId != _library)
          return Err<T>(ErrorCode.incompatibleContext, 'Library mismatch');
        if (meta.actorId != _actor)
          return Err<T>(ErrorCode.permissionDenied, 'Actor mismatch');
        final result = _transaction(_writer, work);
        if (result is Ok<T>) discard();
        return result;
      } on PolicyConflict {
        return Err<T>(ErrorCode.revisionConflict, 'Policy revision conflict');
      } on SqliteException catch (e) {
        return _sqlFailure<T>(e);
      }
    });
    _writes = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  Result<Draft> _save(DraftInput input, CommandMeta meta) {
    final id = input.attempt.value;
    final rows = _writer.select(
      '''
 SELECT d.revision_id,d.draft_version,s.submission_id
 FROM act_attempt a
 LEFT JOIN act_attempt_draft d USING(attempt_id)
 LEFT JOIN act_submission s USING(attempt_id)
 WHERE a.attempt_id=? AND a.learner_id=?
 ''',
      [id, _learner.value],
    );
    if (rows.isEmpty) return Err(ErrorCode.unknownReference, 'Unknown attempt');
    final row = rows.single;
    if (row['submission_id'] != null)
      return Err(ErrorCode.invalidState, 'Already submitted');
    if (meta is CreateCommandMeta && row['revision_id'] != null)
      return Err(ErrorCode.invalidState, 'Draft exists');
    if (row['revision_id'] != meta.expectedRevision?.value)
      return Err(ErrorCode.revisionConflict, 'Draft changed');
    final draft = (
      revision: _revision(),
      version: ((row['draft_version'] as int?) ?? 0) + 1,
      payload: input.payload,
      updatedAt: _clock.nowUtc().toUtc(),
    );
    _writer.execute(
      '''
 INSERT INTO act_attempt_draft(attempt_id,revision_id,draft_version,payload_ref,updated_at)
 VALUES(?,?,?,?,?) ON CONFLICT(attempt_id) DO UPDATE SET
 revision_id=excluded.revision_id, draft_version=excluded.draft_version,
 payload_ref=excluded.payload_ref, updated_at=excluded.updated_at
 ''',
      [
        id,
        draft.revision.value,
        draft.version,
        draft.payload,
        utcStamp(draft.updatedAt),
      ],
    );
    return Ok(draft);
  }

  @override
  Future<Result<ReadSnapshot<StudyState>>> read(
    StudyQuery request,
    QueryContext<EntityId<Profile>> context,
  ) async {
    if (_closing != null) return _failure('closed');
    if (!_validContext(context))
      return Err(ErrorCode.incompatibleContext, 'Invalid study context');
    final snapshot = _cached;
    if (_cachedQuery == request && snapshot != null) return Ok(snapshot);
    final pending = _load(request, _generation);
    _reads.add(pending);
    try {
      return await pending;
    } finally {
      _reads.remove(pending);
    }
  }

  bool _validContext(QueryContext<EntityId<Profile>> context) =>
      context.libraryId == _library &&
      context.context == _profile &&
      context.learnerId == _learner &&
      context.view == QueryView.current;

  Future<Result<ReadSnapshot<StudyState>>> _load(
    StudyQuery query,
    int generation,
  ) async {
    try {
      final row = (await _reader.runSelect(_view, [
        _learner.value,
        query.submitted.value,
        query.draft.value,
        query.purpose,
        query.goal.value,
        query.need.value,
      ])).single;
      RevisionId? revision(String key) =>
          row[key] == null ? null : RevisionId(row[key] as String);
      final draftRevision = revision('draft_revision');
      final decisionRevision = revision('decision_revision');
      final consentRevision = revision('consent_revision');
      final StudyState state = (
        submission: row['submission_id'] as String?,
        decision: row['decision_ref'] as String?,
        decisionRevision: decisionRevision,
        draft: draftRevision == null
            ? null
            : (
                revision: draftRevision,
                version: row['draft_version'] as int,
                payload: row['payload_ref'] as String,
                updatedAt: DateTime.parse(row['updated_at'] as String),
              ),
        consent: row['granted'] == null ? null : row['granted'] == 1,
        consentRevision: consentRevision,
        omissions: row['omissions'] as int,
      );
      final snapshot = ReadSnapshot<StudyState>(
        value: state,
        sourceRevisions: [
          if (draftRevision != null)
            RevisionRef(id: query.draft, revisionId: draftRevision),
          if (decisionRevision != null)
            RevisionRef(id: query.submitted, revisionId: decisionRevision),
        ],
      );
      if (generation == _generation) {
        _cachedQuery = query;
        _cached = snapshot;
      }
      return Ok(snapshot);
    } on SqliteException catch (e) {
      return _sqlFailure(e);
    } on FormatException {
      return _failure('invalid_record');
    }
  }
}

// One statement gives every component the same SQLite read snapshot.
const _view = '''
WITH scope(learner,submitted,draft,purpose,goal,need) AS (VALUES(?,?,?,?,?,?))
SELECT s.submission_id,r.decision_ref,r.revision_id AS decision_revision,
 d.revision_id AS draft_revision,d.draft_version,d.payload_ref,d.updated_at,
 c.granted,c.revision_id AS consent_revision,
 (SELECT count(*) FROM plan_window_outcome w WHERE w.learner_id=q.learner
 AND w.goal_id=q.goal AND w.need_id=q.need AND w.omitted=1) AS omissions
FROM scope q
LEFT JOIN act_attempt a ON a.attempt_id=q.submitted AND a.learner_id=q.learner
LEFT JOIN act_submission s ON s.attempt_id=a.attempt_id
LEFT JOIN act_assessment_revision r ON r.submission_id=s.submission_id
 AND r.revision_no=(SELECT max(revision_no) FROM act_assessment_revision WHERE submission_id=s.submission_id)
LEFT JOIN act_attempt b ON b.attempt_id=q.draft AND b.learner_id=q.learner
LEFT JOIN act_attempt_draft d ON d.attempt_id=b.attempt_id
LEFT JOIN tutor_consent_revision c ON c.learner_id=q.learner AND c.purpose=q.purpose
 AND c.revision_no=(SELECT max(revision_no) FROM tutor_consent_revision WHERE learner_id=q.learner AND purpose=q.purpose)
''';
