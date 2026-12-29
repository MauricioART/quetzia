part of '../quetzia_storage.dart';

abstract final class StudyBlock {}

typedef NavigationBlock = ({
  ProfilePair pair,
  EntityId<StudyBlock> id,
  RevisionId sourceRevision,
});
typedef NavigationScope = ({
  ProfilePair pair,
  LearnerId learner,
  ActorId actor,
});

/// Trusted local metadata lookup. Verify membership, current material revision
/// and the right to open this block. Never load its content here.
typedef BlockAccess = bool Function(
  NavigationScope scope,
  NavigationBlock block,
);

final class ResumeCandidate {
  ResumeCandidate._(this._session, this._position);
  final ProfileSession _session;
  final _Position _position;
}

typedef _Position = ({NavigationBlock block, RevisionId revision});

extension SessionNavigation on ProfileSession {
  bool _permitted(NavigationBlock block) {
    if (block.pair != pair) return false;
    final scope = (pair: pair, learner: store._learner, actor: store._actor);
    try {
      return _blockAccess?.call(scope, block) ?? false;
    } catch (_) {
      // Metadata failures cannot confer access or expose provider errors.
      return false;
    }
  }

  /// Record an actual visit, not a preview. Supply the revision read before
  /// the visit (null on first use). A replay returns the original receipt.
  Future<Result<RevisionId>> rememberBlock(
    NavigationBlock block,
    OperationId operation, {
    RevisionId? expected,
  }) {
    final CommandMeta meta = expected == null
        ? CreateCommandMeta(
            libraryId: pair.library,
            actorId: store._actor,
            operationId: operation,
          )
        : UpdateCommandMeta(
            libraryId: pair.library,
            actorId: store._actor,
            operationId: operation,
            expectedRevision: expected,
          );
    final denied = store._checkCommand<RevisionId>(meta);
    if (denied != null) return Future.value(denied);
    if (block.pair != pair)
      return Future.value(Err(ErrorCode.permissionDenied, 'Block unavailable'));
    return store._write<RevisionId>(
      meta,
      type: 'navigation.remember',
      target: block.id.value,
      body: {'source_revision': block.sourceRevision.value},
      authorize: () => _permitted(block)
          ? null
          : Err(ErrorCode.permissionDenied, 'Block unavailable'),
      apply: (_) {
        final db = store._writer;
        final previous = db
            .select('SELECT revision_id FROM navigation_state WHERE slot=1')
            .firstOrNull;
        if (previous?['revision_id'] != expected?.value)
          return Err(ErrorCode.revisionConflict, 'Position changed');
        final revision = _revision();
        db.execute(
          '''
 INSERT INTO navigation_state(slot,block_id,source_revision,revision_id) VALUES(1,?,?,?)
 ON CONFLICT(slot) DO UPDATE SET block_id=excluded.block_id,
 source_revision=excluded.source_revision, revision_id=excluded.revision_id
 ''',
          [block.id.value, block.sourceRevision.value, revision.value],
        );
        return Ok(revision);
      },
      encode: (revision) => {'revision': revision.value},
      decode: (receipt) => RevisionId(receipt['revision'] as String),
    );
  }

  /// Opaque concurrency token, including when the previous target is unavailable.
  Future<Result<RevisionId?>> positionRevision() =>
      _lookup<RevisionId>((row) => RevisionId(_uuidText(row['revision_id'])));

  Future<Result<ResumeCandidate?>> resumeCandidate() =>
      _lookup<ResumeCandidate>((row) {
        if (entry != ProfileEntry.home) return null;
        final position = _decode(row);
        if (!_permitted(position.block)) return null;
        return ResumeCandidate._(this, position);
      });

  /// Recheck both the stored visit and local permission at the point of use.
  Future<Result<NavigationBlock?>> openCandidate(ResumeCandidate candidate) =>
      _lookup<NavigationBlock>((row) {
        if (!identical(candidate._session, this) || entry != ProfileEntry.home)
          return null;
        final position = _decode(row);
        return position == candidate._position && _permitted(position.block)
            ? position.block
            : null;
      });

  _Position _decode(Map<String, Object?> row) => (
    block: (
      pair: pair,
      id: EntityId<StudyBlock>(_uuidText(row['block_id'])),
      sourceRevision: RevisionId(_uuidText(row['source_revision'])),
    ),
    revision: RevisionId(_uuidText(row['revision_id'])),
  );

  Future<Result<T?>> _lookup<T>(
    T? Function(Map<String, Object?>) resolve,
  ) async {
    // A previously submitted visit can still be in the writer queue.
    // Observe its commit before deciding whether an offer is still current.
    await store._writes;
    final denied = store._guard<T?>();
    if (denied != null) return denied;
    final pending = store._reader.runSelect(
      'SELECT * FROM navigation_state WHERE slot=1',
      [],
    );
    store._reads.add(pending);
    try {
      final rows = await pending;
      final expired = store._guard<T?>();
      if (expired != null) return expired;
      final result = rows.isEmpty ? null : resolve(rows.single);
      return store._guard<T?>() ?? Ok<T?>(result);
    } on FormatException {
      return Ok<T?>(null);
    } on OpeningIssue {
      return Ok<T?>(null);
    } on SqliteException catch (error) {
      return LibraryStore._sqlFailure(error);
    } finally {
      store._reads.remove(pending);
    }
  }
}
