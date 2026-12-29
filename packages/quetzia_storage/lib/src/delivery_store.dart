part of 'dispatch.dart';

sealed class _Decision {
  const _Decision();
}

enum _Outcome implements _Decision { done, pending, skip, released }

enum _Dependency { missing, queued, done }

final class _Missing extends _Decision {
  const _Missing(this.event);
  final LocalEnvelope event;
}

typedef _Reply = ({_Call call, String? error});

final class _Call extends _Decision {
  const _Call(this.event, this.source, this.consumer);
  final LocalEnvelope event;
  final CommandMeta source;
  final String consumer;
  OperationId operation(String step) {
    if (step.trim().isEmpty) throw ArgumentError('Missing destination step');
    final bytes = utf8.encode(
      jsonEncode([
        'delivery.v1',
        source.libraryId.value,
        source.actorId.value,
        source.operationId.value,
        consumer,
        event.id.value,
        step,
      ]),
    );
    return OperationId('delivery.v1.${sha256.convert(bytes)}');
  }
}

/// Only typed effects are available to a local handler, during its own turn.
final class DeliveryTransaction {
  DeliveryTransaction._(this._db, this._source, this._stamp);
  final Database _db;
  final CommandMeta _source;
  final String _stamp;
  bool _active = true;
  final _emitted = <String>{};
  void emit(PendingEvent event) {
    if (!_active) throw StateError('Expired delivery');
    appendEvents(_db, _source, _stamp, [event]);
    _emitted.add(event.type);
  }
}

final class _DeliveryStore {
  _DeliveryStore(this.db, this.clock, this.scope, this.changed);
  final Database db;
  final Clock clock;
  final DeliveryScope scope;
  final void Function() changed;

  bool get inScope => db.select(
    'SELECT 1 FROM library_scope WHERE slot=1 AND library_id=? AND profile_id=?',
    [scope.library.value, scope.profile],
  ).isNotEmpty;

  bool _authorized(Subscription sub, Row row) {
    try {
      final type = row['event_type'] as String;
      return sub.permits(scope, (
        entity: EntityId<Object>(row['entity_id'] as String),
        revision: RevisionId(row['revision_id'] as String),
        type: type,
      ));
    } catch (_) {
      return false;
    }
  }

  Result<DeliveryStatus> status(Subscription sub, EntityId<LocalEvent> id) {
    final denied = Err<DeliveryStatus>(
      ErrorCode.permissionDenied,
      'Unavailable delivery',
    );
    if (!inScope) return denied;
    final rows = db.select(
      'SELECT event_type,entity_id,revision_id FROM outbox WHERE library_id=? AND event_id=?',
      [scope.library.value, id.value],
    );
    if (rows.isEmpty || !_authorized(sub, rows.single)) return denied;
    final mark = db.select(
      'SELECT state,attempts,last_error,pending_revision_id FROM consumer_delivery WHERE consumer=? AND event_id=?',
      [sub.id, id.value],
    ).firstOrNull;
    final waiting = mark?['pending_revision_id'] as String?;
    return Ok((
      state: mark?['state'] as String? ?? 'pending',
      attempts: mark?['attempts'] as int? ?? 0,
      reason: mark?['last_error'] as String?,
      waiting: waiting == null ? null : RevisionId(waiting),
    ));
  }

  _Dependency dependency(Subscription sub, LocalEnvelope event) {
    var found = false;
    for (final type in sub.versions.keys.where(
      (t) => sub.group(t) == sub.group(event.type),
    )) {
      final rows = db.select(predecessorSql, [
        sub.id,
        scope.library.value,
        event.entity.value,
        event.predecessor!.value,
        type,
      ]);
      if (rows.isEmpty) continue;
      if (rows.single['state'] == 'done') return _Dependency.done;
      found = true;
    }
    return found ? _Dependency.queued : _Dependency.missing;
  }

  bool _released(Subscription sub, LocalEnvelope event) {
    if (!sub.ordered) return false;
    return sub.versions.keys
        .where((t) => sub.group(t) == sub.group(event.type))
        .any(
          (type) => db
              .select(
                '''
 SELECT 1 FROM consumer_delivery d JOIN outbox o ON d.event_id=o.event_id
 WHERE d.consumer=? AND d.state='waiting' AND d.pending_revision_id=?
 AND o.library_id=? AND o.entity_id=? AND o.event_type=? LIMIT 1
 ''',
                [
                  sub.id,
                  event.revision.value,
                  scope.library.value,
                  event.entity.value,
                  type,
                ],
              )
              .isNotEmpty,
        );
  }

  _Decision process(
    Subscription sub,
    int seq,
    String id,
    void Function() notify,
    _Reply? reply,
    bool repeating,
    DispatchConfig config,
  ) {
    db.execute('BEGIN IMMEDIATE');
    var emitted = false;
    try {
      final result = _apply(sub, seq, id, reply, repeating, (type) {
        if (config.consumers.any((sub) => sub.versions.containsKey(type)))
          emitted = true;
      });
      db.execute('COMMIT');
      if (result == _Outcome.done || result == _Outcome.released) {
        _checkpoint(DeliveryPoint.committed);
        changed();
        if (emitted) notify();
      }
      return result;
    } catch (_) {
      if (db.autocommit) throw const UncertainCommit();
      try {
        db.execute('ROLLBACK');
      } on SqliteException {
        throw const UncertainCommit();
      }
      rethrow;
    }
  }

  _Decision _apply(
    Subscription sub,
    int seq,
    String id,
    _Reply? reply,
    bool repeating,
    void Function(String) emitted,
  ) {
    if (!inScope) return _Outcome.pending;
    final rows = db.select(
      'SELECT event_type,entity_id,revision_id,schema_version FROM outbox WHERE library_id=? AND seq=? AND event_id=?',
      [scope.library.value, seq, id],
    );
    if (rows.isEmpty) return _Outcome.pending;
    final row = rows.single;
    final type = row['event_type'] as String;
    final versions = sub.versions[type];
    if (versions == null) return _Outcome.skip;
    final key = [sub.id, id];
    final marks = db.select(
      'SELECT state FROM consumer_delivery WHERE consumer=? AND event_id=?',
      key,
    );
    if (marks.isNotEmpty && marks.single['state'] == 'done')
      return _Outcome.skip;
    if (repeating && (marks.isEmpty || marks.single['state'] != 'waiting'))
      return _Outcome.skip;
    _Decision record(String? error, [RevisionId? waiting]) {
      final state = error == null
          ? 'done'
          : waiting == null
          ? 'pending'
          : 'waiting';
      db.execute(
        '''INSERT INTO consumer_delivery(consumer,event_id,state,attempts,last_error,pending_revision_id)
 VALUES(?,?,?,1,?,?) ON CONFLICT(consumer,event_id) DO UPDATE SET
 state=excluded.state,attempts=attempts+1,last_error=excluded.last_error,pending_revision_id=excluded.pending_revision_id
 WHERE state!='done' ''',
        [...key, state, error, waiting?.value],
      );
      if (error == null) _checkpoint(DeliveryPoint.marked);
      return error == null ? _Outcome.done : _Outcome.pending;
    }

    if (!_authorized(sub, row)) return record('permission_denied');
    if (!versions.contains(row['schema_version']))
      return record('unsupported_version');
    final details = db.select('SELECT * FROM outbox WHERE seq=?', [seq]).single;
    final LocalEnvelope event;
    final CreateCommandMeta source;
    try {
      event = decodeEnvelope(
        details,
        scope.library,
        decode: sub.decodePredecessor,
      );
      source = CreateCommandMeta(
        libraryId: scope.library,
        actorId: ActorId(details['actor_id'] as String),
        operationId: OperationId(details['operation_id'] as String),
      );
    } catch (_) {
      return record('invalid_reference');
    }
    if (!_authorized(sub, row)) return record('permission_denied');
    if (sub.ordered && event.predecessor != null) {
      final status = dependency(sub, event);
      if (status != _Dependency.done) {
        if (!repeating) record('predecessor_missing', event.predecessor);
        if (!repeating && status == _Dependency.missing && sub.recover != null)
          return _Missing(event);
        return _Outcome.pending;
      }
    }
    _Decision finish(String? error) {
      final result = record(error);
      return error == null && _released(sub, event)
          ? _Outcome.released
          : result;
    }

    if (sub.send != null) {
      if (reply == null) return _Call(event, source, sub.id);
      if (event != reply.call.event || source.key != reply.call.source.key)
        return record('operation_conflict');
      return finish(reply.error);
    }
    // Roll back rejected effects before recording the reason. Both decisions
    // remain in the same writer turn, so a late failure cannot replace done.
    db.execute('SAVEPOINT effect');
    final tx = DeliveryTransaction._(db, source, utcStamp(clock.nowUtc()));
    String? failure;
    try {
      final outcome = sub.apply!(event, tx);
      _checkpoint(DeliveryPoint.effect);
      if (outcome is Err) failure = _reason(outcome.code);
      if (!_authorized(sub, row)) failure = 'permission_denied';
    } catch (_) {
      failure = 'retryable';
    } finally {
      tx._active = false;
    }
    if (failure != null) db.execute('ROLLBACK TO effect');
    db.execute('RELEASE effect');
    if (failure == null) tx._emitted.forEach(emitted);
    return finish(failure);
  }
}

const predecessorSql = '''
 SELECT d.state FROM outbox o LEFT JOIN consumer_delivery d
 ON d.event_id=o.event_id AND d.consumer=?
 WHERE o.library_id=? AND o.entity_id=? AND o.revision_id=? AND o.event_type=?
 ORDER BY (d.state='done') DESC LIMIT 1
 ''';
