import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:sqlite3/sqlite3.dart';

import 'command_writer.dart';
import 'migrations.dart';
import 'outbox.dart';

part 'delivery_store.dart';

typedef DeliveryScope = ({
  LibraryId library,
  String profile,
  LearnerId learner,
  ActorId actor,
});
typedef EventIdentity = ({
  EntityId<Object> entity,
  RevisionId revision,
  String type,
});
typedef Authorize = bool Function(DeliveryScope, EventIdentity);
typedef LocalAction = Result<void> Function(LocalEnvelope, DeliveryTransaction);

/// Resolve the payload from the referenced immutable revision. Use the same
/// step name (or a domain-specific stable key) on every durable retry.
typedef OwnerAction = Future<Result<Object?>> Function(
  LocalEnvelope,
  OperationId Function(String step),
);
typedef DeliveryStatus = ({
  String state,
  int attempts,
  String? reason,
  RevisionId? waiting,
});
typedef DispatchReport = ({
  int examined,
  int completed,
  int deferred,
  int skipped,
  int passes,
});
typedef _Serialize = Future<Result<T>> Function<T>(Result<T> Function() work);
typedef _Select = Future<List<Map<String, Object?>>> Function(
  String,
  List<Object?>,
);

/// Trusted adapter registration. Never constructed from a client request.
final class Subscription {
  Subscription({
    required this.id,
    required Map<String, Set<int>> versions,
    required this.authorize,
    this.apply,
    this.send,
    this.ordered = false,
    this.recover,
    this.family,
    this.decodePredecessor,
  }) : versions = Map.unmodifiable({
         for (final entry in versions.entries)
           entry.key: Set<int>.unmodifiable(entry.value),
       }) {
    if (id.trim().isEmpty ||
        (apply == null) == (send == null) ||
        versions.isEmpty ||
        versions.entries.any(
          (e) =>
              e.key.trim().isEmpty ||
              e.value.isEmpty ||
              e.value.any((v) => v < 1),
        )) {
      throw ArgumentError('Invalid subscription');
    }
  }
  final String id;
  final Map<String, Set<int>> versions;
  final Authorize authorize;
  final LocalAction? apply;
  final OwnerAction? send;
  final DecodePredecessor? decodePredecessor;
  final bool ordered;

  /// Ask the authorized owner to restore the exact missing event via its
  /// durable command. The callback itself is never proof of delivery.
  final Future<void> Function(LocalEnvelope)? recover;
  final String Function(String type)? family;
  bool permits(DeliveryScope scope, EventIdentity identity) {
    try {
      return versions.containsKey(identity.type) && authorize(scope, identity);
    } catch (_) {
      return false;
    }
  }

  String group(String type) => family?.call(type) ?? type;
}

final class DispatchConfig {
  DispatchConfig(Iterable<Subscription> subscriptions, {this.pageSize = 100})
    : consumers = List.unmodifiable(subscriptions) {
    if (pageSize < 1 ||
        pageSize > 100 ||
        consumers.map((c) => c.id).toSet().length != consumers.length) {
      throw ArgumentError('Invalid dispatch configuration');
    }
  }
  final List<Subscription> consumers;
  final int pageSize;
}

enum DeliveryPoint { effect, marked, committed }

final _observer = Object();
typedef _Observe = void Function(DeliveryPoint);
T observeDelivery<T>(_Observe observer, T Function() run) =>
    runZoned(run, zoneValues: {_observer: observer});
void _checkpoint(DeliveryPoint point) =>
    (Zone.current[_observer] as _Observe?)?.call(point);

final class Dispatcher {
  Dispatcher({
    required this.config,
    required this.scope,
    required Database writer,
    required Clock clock,
    required _Serialize serialize,
    required _Select select,
    required bool Function() stopped,
    required void Function() changed,
  }) : _serialize = serialize,
       _select = select,
       _stopped = stopped,
       _store = _DeliveryStore(writer, clock, scope, changed);
  final DispatchConfig config;
  final DeliveryScope scope;
  final _DeliveryStore _store;
  final _Serialize _serialize;
  final _Select _select;
  final bool Function() _stopped;
  Future<Result<DispatchReport>>? _running;
  bool _again = false;

  Future<void> get idle async {
    await _running;
  }

  Future<Result<DeliveryStatus>> status(
    String consumer,
    EntityId<LocalEvent> id,
  ) {
    if (_stopped())
      return Future.value(Err(ErrorCode.storageError, 'Closed dispatcher'));
    final sub = config.consumers.where((c) => c.id == consumer).firstOrNull;
    if (sub == null)
      return Future.value(
        Err(ErrorCode.permissionDenied, 'Unavailable delivery'),
      );
    return _serialize(() => _store.status(sub, id));
  }

  void notify() {
    if (config.consumers.isEmpty || _stopped()) return;
    _again = true;
    resume();
  }

  Future<Result<DispatchReport>> resume() {
    if (_stopped())
      return Future.value(Err(ErrorCode.storageError, 'Closed dispatcher'));
    return _running ??= _drain();
  }

  Future<Result<DispatchReport>> _drain() async {
    var completed = 0, deferred = 0, skipped = 0, passes = 0;
    try {
      do {
        _again = false;
        final rows = await _select(
          'SELECT max(seq) AS last FROM outbox NOT INDEXED WHERE library_id=? AND EXISTS (SELECT 1 FROM library_scope WHERE slot=1 AND library_id=? AND profile_id=?)',
          [scope.library.value, scope.library.value, scope.profile],
        );
        final last = rows.single['last'] as int? ?? 0;
        // Each extra pass requires a newly committed prerequisite. Only
        // waiting pairs are eligible again within this fixed window.
        var repeating = false;
        bool progress;
        do {
          progress = false;
          var cursor = 0;
          passes++;
          while (!_stopped() && cursor < last) {
            final page = await _select(
              'SELECT seq,event_id,event_type FROM outbox NOT INDEXED WHERE library_id=? AND seq>? AND seq<=? ORDER BY seq LIMIT ?',
              [scope.library.value, cursor, last, config.pageSize],
            );
            if (page.isEmpty) break;
            for (final row in page) {
              cursor = row['seq'] as int;
              for (final sub in config.consumers) {
                if (_stopped()) break;
                if (!sub.versions.containsKey(row['event_type'])) continue;
                final result = await _deliver(
                  sub,
                  cursor,
                  row['event_id'] as String,
                  repeating,
                );
                if (result == _Outcome.released) progress = true;
                switch (result) {
                  case _Outcome.done || _Outcome.released:
                    completed++;
                  case _Outcome.skip:
                    skipped++;
                  default:
                    deferred++;
                }
              }
            }
          }
          repeating = true;
        } while (progress && !_stopped());
      } while (_again && !_stopped());
      return Ok((
        examined: completed + deferred + skipped,
        completed: completed,
        deferred: deferred,
        skipped: skipped,
        passes: passes,
      ));
    } catch (_) {
      return Err(ErrorCode.storageError, 'Delivery unavailable');
    } finally {
      _running = null;
    }
  }

  Future<bool> _hasRecoveredEvent(LocalEnvelope event, Subscription sub) async {
    final result = await _serialize(
      () => Ok(
        _store.inScope && _store.dependency(sub, event) != _Dependency.missing,
      ),
    );
    return result is Ok<bool> && result.value;
  }

  Future<_Decision> _deliver(
    Subscription sub,
    int seq,
    String id,
    bool repeating,
  ) async {
    Future<_Decision> turn([_Reply? reply]) async {
      if (_stopped()) return _Outcome.pending;
      final result = await _serialize(
        () =>
            Ok(_store.process(sub, seq, id, notify, reply, repeating, config)),
      );
      return result is Ok<_Decision> ? result.value : _Outcome.pending;
    }

    final action = await turn();
    if (action is _Outcome) return action;
    // Finish the writer turn, including already scheduled revocations.
    await Future<void>.value();
    if (_stopped()) return _Outcome.pending;
    // Authorization may have changed while leaving the writer queue.
    final event = switch (action) {
      _Call(:final event) || _Missing(:final event) => event,
      _ => null,
    };
    if (event != null &&
        !sub.permits(scope, (
          entity: event.entity,
          revision: event.revision,
          type: event.type,
        ))) {
      if (action is _Call)
        return turn((call: action, error: 'permission_denied'));
      return _Outcome.pending;
    }
    if (action is _Missing) {
      try {
        await sub.recover!(action.event);
      } catch (_) {
        // Only a durable event can release the wait, even after a lost reply.
      }
      if (!_stopped() && await _hasRecoveredEvent(action.event, sub))
        _again = true;
    }
    if (action is! _Call) return action;
    final Result<Object?> result;
    try {
      result = await sub.send!(action.event, action.operation);
    } catch (_) {
      return turn((call: action, error: 'retryable'));
    }
    return turn((
      call: action,
      error: result is Err ? _reason(result.code) : null,
    ));
  }
}

String _reason(ErrorCode code) => switch (code) {
  ErrorCode.idempotencyConflict => 'operation_conflict',
  ErrorCode.permissionDenied => 'permission_denied',
  _ => 'retryable',
};
