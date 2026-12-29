import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart'
    show QueryExecutorUser, QueryExecutor, OpeningDetails;
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:sqlite3/sqlite3.dart';

import 'src/schema_v1.dart';
import 'src/schema_v5.dart';
import 'src/migrations.dart';
import 'src/command_writer.dart';
import 'src/dispatch.dart';
import 'src/outbox.dart' show LocalEvent;
import 'src/recovery.dart';
import 'src/policy_metadata.dart';
import 'src/policy_writer.dart';
export 'src/policy_metadata.dart'
    show Policy, PolicyMetadata, PolicyResolution, PolicyStatus;
part 'src/policy_repository.dart';
part 'src/library_paths.dart';
part 'src/profile_registry.dart';
part 'src/profile_coordinator.dart';
part 'src/navigation_repository.dart';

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

T _transaction<T>(
  Database db,
  T Function() work, {
  void Function()? rolledBack,
}) {
  db.execute('BEGIN IMMEDIATE');
  try {
    final result = work();
    db.execute('COMMIT');
    return result;
  } catch (_) {
    if (!db.autocommit) {
      db.execute('ROLLBACK');
      rolledBack?.call();
    }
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

  /// Relative name of the verified pre-migration copy, when this open upgraded a library.
  final String? migrationBackup;
  Future<void> _writes = Future.value();
  Future<void>? _closing;
  bool _provisional = false;
  bool Function()? _permit;
  void Function(Future<void>)? _onClosing;

  // The grant belongs to this opening only. Revocation retires even a
  // retained handle. Accepted writes check the grant again in their turn.
  bool _authorized() {
    final permit = _permit;
    if (permit == null || permit()) return true;
    if (_closing == null) unawaited(close());
    return false;
  }

  Err<T>? _guard<T>() {
    if (_permit == null) return null;
    if (!_authorized())
      return Err(ErrorCode.permissionDenied, 'Profile unavailable');
    if (_uncertain) return _failure('reopen_required', retryable: true);
    if (_closing != null) return Err(ErrorCode.invalidState, 'Expired session');
    return null;
  }

  bool get _stopped => _provisional || _closing != null || !_authorized();

  Future<Result<T>> _delivery<T>(Result<T> Function() work) => _serialize(() {
    if (_stopped) return Err<T>(ErrorCode.invalidState, 'Delivery unavailable');
    return work();
  });
  final _reads = <Future<Object?>>{};
  late final PolicyPorts policies = PolicyPorts._(this);
  int _generation = 0;
  StudyQuery? _cachedQuery;
  ReadSnapshot<StudyState>? _cached;

  /// The caller supplies an authorized scope and an existing library directory.
  /// On storage failure, details.action guides explicit recovery. A relative
  /// backup reference describes this attempt only, never permission to restore.
  /// Retry an existing library with create=false to revalidate committed data.
  static Future<Result<LibraryStore>> open({
    required Directory directory,
    required EntityId<Profile> profile,
    required LibraryId library,
    required LearnerId learner,
    required ActorId actor,
    required Clock clock,
    bool create = false,
    int busyTimeoutMs = 1000,
    DispatchConfig? dispatch,
  }) => _open(
    directory: directory,
    profile: profile,
    library: library,
    learner: learner,
    actor: actor,
    clock: clock,
    create: create,
    busyTimeoutMs: busyTimeoutMs,
    dispatch: dispatch,
  );

  static Future<Result<LibraryStore>> _open({
    required Directory directory,
    required EntityId<Profile> profile,
    required LibraryId library,
    required LearnerId learner,
    required ActorId actor,
    required Clock clock,
    bool create = false,
    int busyTimeoutMs = 1000,
    DispatchConfig? dispatch,
    bool provisional = false,
  }) async {
    if (busyTimeoutMs < 0 || busyTimeoutMs > 60000)
      return Err(ErrorCode.invalidInput, 'Invalid busy timeout');
    final String path;
    try {
      path = p.join(directory.resolveSymbolicLinksSync(), 'library.db');
    } on FileSystemException {
      return OpeningIssue.directory.error();
    }
    if (!_reserved.add(path)) return OpeningIssue.inUse.error();
    RandomAccessFile? lock;
    Database? db;
    NativeDatabase? reader;
    var opened = false;
    File? unfinished;
    final backup = MigrationBackup();
    Err<LibraryStore> failure(OpeningIssue issue) =>
        issue.error(backup: backup.reference, verified: backup.verified);
    var migrated = false;
    try {
      final file = File(path);
      if (!create && !file.existsSync()) return OpeningIssue.missing.error();
      lock = File('$path.lock').openSync(mode: FileMode.append);
      try {
        lock.lockSync(FileLock.exclusive);
      } on FileSystemException {
        return OpeningIssue.inUse.error();
      }
      if (create && file.existsSync())
        return Err(ErrorCode.invalidState, 'Library already exists');
      int? checkedVersion;
      if (create) {
        // Reserve a new file exclusively so a failed initialization can only
        // discard the empty library created by this call.
        file.createSync(exclusive: true);
        unfinished = file;
      } else {
        // SQLite sees the committed WAL even when the main header is stale.
        final probe = sqlite3.open(path, mode: OpenMode.readOnly);
        try {
          probe.execute('PRAGMA busy_timeout=$busyTimeoutMs');
          checkpoint(OpeningPoint.inspect);
          checkedVersion = inspectLibrary(probe, profile.value, library.value);
        } finally {
          probe.close();
        }
      }
      checkpoint(OpeningPoint.writer);
      db = sqlite3.open(path, mode: OpenMode.readWrite);
      final writer = db;
      writer.execute('PRAGMA busy_timeout=$busyTimeoutMs');
      if (!create &&
          inspectLibrary(writer, profile.value, library.value) !=
              checkedVersion) {
        throw OpeningIssue.uncertain;
      }
      writer.execute('PRAGMA foreign_keys=ON');
      writer.execute('PRAGMA synchronous=FULL');
      if (writer.select('PRAGMA journal_mode=WAL').single.values.single !=
              'wal' ||
          writer.select('PRAGMA foreign_keys').single.values.single != 1 ||
          writer.select('PRAGMA synchronous').single.values.single != 2)
        return OpeningIssue.configuration.error();
      if (create) {
        // Only a verified rollback makes this file safe to remove. A lost
        // acknowledgement or a reader failure may follow a durable commit.
        unfinished = null;
        _transaction(
          writer,
          () {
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
            applyPendingSchemas(writer, clock.nowUtc());
          },
          rolledBack: () {
            unfinished = file;
          },
        );
      }
      if (checkedVersion != null && checkedVersion < currentSchemaVersion) {
        await _upgrade(writer, path, clock, backup);
        migrated = true;
        checkpoint(OpeningPoint.committed);
      }
      reader = NativeDatabase.opened(
        sqlite3.open(path, mode: OpenMode.readOnly),
      );
      await reader.ensureOpen(_Reader());
      await _Reader.configure(reader);
      checkpoint(OpeningPoint.readerReady);
      final store = LibraryStore._(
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
      );
      store._provisional = provisional;
      store._dispatch = Dispatcher(
        config: dispatch ?? DispatchConfig([]),
        scope: (
          library: library,
          profile: profile.value,
          learner: learner,
          actor: actor,
        ),
        writer: writer,
        clock: clock,
        serialize: store._delivery,
        select: store._dispatchSelect,
        stopped: () => store._stopped,
        changed: store.discard,
      );
      opened = true;
      if (!provisional) store._dispatch.notify();
      return Ok(store);
    } on ScopeMismatch {
      return Err(ErrorCode.incompatibleContext, 'Library scope mismatch');
    } on OpeningIssue catch (issue) {
      return failure(issue);
    } on SqliteException catch (e) {
      final issue = OpeningIssue.fromSql(e);
      return failure(
        migrated && issue == OpeningIssue.database
            ? OpeningIssue.readerFailed
            : issue,
      );
    } on FileSystemException {
      return failure(
        migrated ? OpeningIssue.readerFailed : OpeningIssue.filesystem,
      );
    } on StateError {
      return failure(
        migrated ? OpeningIssue.readerFailed : OpeningIssue.configuration,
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

  static Future<void> _upgrade(
    Database writer,
    String path,
    Clock clock,
    MigrationBackup backup,
  ) async {
    try {
      checkpoint(OpeningPoint.beforeCopy);
      await backup.create(writer, path);
    } on Exception {
      throw OpeningIssue.backupFailed;
    } on StateError {
      throw OpeningIssue.backupFailed;
    }
    // A failed COMMIT may have ended the transaction. Only promise rollback
    // after observing that ROLLBACK itself succeeded.
    try {
      checkpoint(OpeningPoint.verified);
      writer.execute('BEGIN IMMEDIATE');
      try {
        applyPendingSchemas(writer, clock.nowUtc());
        writer.execute('COMMIT');
        checkpoint(OpeningPoint.commitReturned);
      } catch (_) {
        if (writer.autocommit) throw OpeningIssue.uncertain;
        try {
          writer.execute('ROLLBACK');
        } on SqliteException {
          throw OpeningIssue.uncertain;
        }
        rethrow;
      }
    } on OpeningIssue {
      rethrow;
    } on SqliteException catch (e) {
      final issue = OpeningIssue.fromSql(e);
      if (issue != OpeningIssue.database) throw issue;
      throw OpeningIssue.migrationFailed;
    } on Exception {
      throw OpeningIssue.migrationFailed;
    } on StateError {
      throw OpeningIssue.migrationFailed;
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

  late final Dispatcher _dispatch;

  Future<List<Map<String, Object?>>> _dispatchSelect(
    String sql,
    List<Object?> args,
  ) async {
    if (_stopped) throw StateError('Closed reader');
    final read = _reader.runSelect(sql, args);
    _reads.add(read);
    try {
      return await read;
    } finally {
      _reads.remove(read);
    }
  }

  /// Join an active pass or recheck pending work after support or access changes.
  Future<Result<DispatchReport>> resumeDeliveries() async {
    final denied = _guard<DispatchReport>();
    if (denied != null) return denied;
    final result = await _dispatch.resume();
    return _guard<DispatchReport>() ?? result;
  }

  Future<Result<DeliveryStatus>> deliveryStatus(
    String consumer,
    EntityId<LocalEvent> id,
  ) async {
    final denied = _guard<DeliveryStatus>();
    if (denied != null) return denied;
    final result = await _dispatch.status(consumer, id);
    return _guard<DeliveryStatus>() ?? result;
  }

  /// Wait for the current dispatch without requesting a retry.
  Future<void> get deliveriesIdle => _dispatch.idle;

  Future<void> close() {
    if (_closing != null) return _closing!;
    final closing = _closing = _finish();
    _onClosing?.call(closing);
    return closing;
  }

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

  Err<T>? _checkCommand<T>(CommandMeta meta) {
    final denied = _guard<T>();
    if (denied != null) return denied;
    if (_provisional) return Err(ErrorCode.invalidState, 'Provisional library');
    if (_closing != null) return _failure('closed');
    if (meta.libraryId != _library) {
      return Err(ErrorCode.incompatibleContext, 'Library mismatch');
    }
    if (meta.actorId != _actor) {
      return Err(ErrorCode.permissionDenied, 'Actor mismatch');
    }
    return null;
  }

  @override
  Future<Result<Draft>> execute(DraftInput request, CommandMeta meta) {
    final denied = _checkCommand<Draft>(meta);
    if (denied != null) return Future.value(denied);
    if (request.payload.trim().isEmpty) {
      return Future.value(
        Err(ErrorCode.invalidInput, 'Missing private reference'),
      );
    }
    final id = request.attempt.value;
    return _write<Draft>(
      meta,
      type: 'draft.save',
      target: id,
      body: {'payload_ref': request.payload},
      authorize: () {
        final accessible = _writer.select(
          'SELECT 1 FROM act_attempt WHERE attempt_id=? AND learner_id=?',
          [id, _learner.value],
        );
        return accessible.isEmpty
            ? Err(ErrorCode.unknownReference, 'Unknown attempt')
            : null;
      },
      apply: (_) => _save(request, meta),
      encode: (value) => {
        'attempt': id,
        'revision': value.revision.value,
        'version': value.version,
        'updated_at': utcStamp(value.updatedAt),
      },
      decode: (record) {
        if (record
            case {
              'attempt': final String attempt,
              'revision': final String revision,
              'version': final int version,
              'updated_at': final String stamp,
            }
            when attempt == id && version > 0) {
          final date = DateTime.parse(stamp);
          if (utcStamp(date) == stamp)
            return (
              revision: RevisionId(revision),
              version: version,
              updatedAt: date,
              payload: request.payload,
            );
        }
        throw const FormatException('Invalid draft receipt');
      },
    );
  }

  bool _uncertain = false;
  Future<Result<T>> _write<T>(
    CommandMeta meta, {
    required String type,
    required String target,
    required JsonObject body,
    Err<T>? Function()? authorize,
    required CommandAction<T> apply,
    required JsonObject Function(T) encode,
    required T Function(JsonObject) decode,
  }) {
    final result = _serialize(
      () => runCommand<T>(
        db: _writer,
        meta: meta,
        type: type,
        hash: commandHash(type, target, meta, body),
        authorize: () {
          if (!_authorized())
            return Err<T>(ErrorCode.permissionDenied, 'Profile unavailable');
          if (_writer.select(
            'SELECT 1 FROM library_scope WHERE slot=1 AND library_id=? AND profile_id=?',
            [_library.value, _profile.value],
          ).isEmpty) {
            return Err<T>(ErrorCode.incompatibleContext, 'Scope changed');
          }
          return authorize?.call();
        },
        apply: apply,
        encode: encode,
        decode: decode,
        clock: _clock,
        changed: discard,
        eventsCommitted: _dispatch.notify,
      ),
    );
    if (_permit == null) return result;
    return result.then<Result<T>>((reply) => _guard<T>() ?? reply);
  }

  // Accepted commands and deliveries share a writer and drain on close.
  Future<Result<T>> _serialize<T>(Result<T> Function() work) {
    final next = _writes.then<Result<T>>((_) {
      if (_uncertain) return _failure('reopen_required', retryable: true);
      try {
        return work();
      } on UncertainCommit {
        _uncertain = true;
        discard();
        // Closing waits for the queue, including this turn. Do not await here.
        close();
        return _failure('reopen_required', retryable: true);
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
    final denied = _guard<ReadSnapshot<StudyState>>();
    if (denied != null) return denied;
    if (_closing != null) return _failure('closed');
    if (!_validContext(context))
      return Err(ErrorCode.incompatibleContext, 'Invalid study context');
    final snapshot = _cached;
    // A cached reply can cross a switch in the same event-loop turn.
    final pending = _cachedQuery == request && snapshot != null
        ? Future<Result<ReadSnapshot<StudyState>>>.value(Ok(snapshot))
        : _load(request, _generation);
    _reads.add(pending);
    try {
      final result = await pending;
      return _guard<ReadSnapshot<StudyState>>() ?? result;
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
