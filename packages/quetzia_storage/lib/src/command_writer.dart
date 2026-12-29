import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:sqlite3/sqlite3.dart';

import 'migrations.dart';
import 'outbox.dart';

enum CommandPoint { mutated, receipt, events, committed }

final _observerKey = Object();
typedef _Observer = void Function(CommandPoint);
T observeCommands<T>(_Observer observer, T Function() run) =>
    runZoned(run, zoneValues: {_observerKey: observer});
void _checkpoint(CommandPoint point) =>
    (Zone.current[_observerKey] as _Observer?)?.call(point);

typedef CommandAction<T> = Result<T> Function(void Function(PendingEvent) emit);

typedef JsonObject = Map<String, Object?>;

final class _DigestSink implements Sink<Digest> {
  late final Uint8List value;
  @override
  void add(Digest digest) {
    value = Uint8List.fromList(digest.bytes);
  }

  @override
  void close() {}
}

Uint8List commandHash(
  String type,
  String target,
  CommandMeta meta,
  JsonObject body,
) {
  final output = _DigestSink();
  final input = sha256.startChunkedConversion(output);
  for (final chunk in commandBytes(
    type: type,
    version: 1,
    target: target,
    expectedRevision: meta.expectedRevision?.value,
    body: body,
  )) {
    input.add(chunk);
  }
  input.close();
  return output.value;
}

/// The caller must retire the connection and inspect the file on reopening.
final class UncertainCommit implements Exception {
  const UncertainCommit();
}

Err<T> _invalid<T>() => Err(ErrorCode.storageError, 'Invalid operation record');

/// Synchronous. The library's single writer holds the turn until commit.
/// Rejecting a command after a partial write must roll back that write too.
Result<T> runCommand<T>({
  required Database db,
  required CommandMeta meta,
  required String type,
  required Uint8List hash,
  required Err<T>? Function() authorize,
  required CommandAction<T> apply,
  required JsonObject Function(T) encode,
  required T Function(JsonObject) decode,
  required Clock clock,
  required void Function() changed,
  void Function()? eventsCommitted,
}) {
  final key = [
    meta.libraryId.value,
    meta.actorId.value,
    meta.operationId.value,
  ];
  db.execute('BEGIN IMMEDIATE');
  try {
    final denied = authorize();
    if (denied != null) {
      db.execute('ROLLBACK');
      return denied;
    }
    final rows = db.select(
      'SELECT * FROM command_result WHERE library_id=? AND actor_id=? AND operation_id=?',
      key,
    );
    if (rows.isNotEmpty) {
      final row = rows.single;
      final stored = row['payload_hash'] as Uint8List;
      if (Digest(stored) != Digest(hash)) {
        db.execute('ROLLBACK');
        return Err(ErrorCode.idempotencyConflict, 'Operation already used');
      }
      if (row['command_type'] != type ||
          row['command_version'] != 1 ||
          row['result_version'] != 1) {
        throw const FormatException('Unsupported receipt');
      }
      final record = jsonDecode(row['result_json'] as String);
      if (record
          case {
            'value': final JsonObject value,
            'warnings': final List warnings,
          }
          when warnings.every((w) => w is String)) {
        final result = Ok(decode(value), warnings: warnings.cast<String>());
        db.execute('ROLLBACK');
        return result;
      }
      throw const FormatException('Invalid receipt');
    }
    final events = <PendingEvent>[];
    final result = apply(events.add);
    _checkpoint(CommandPoint.mutated);
    if (result is Err<T>) {
      db.execute('ROLLBACK');
      return result;
    }
    final ok = result as Ok<T>;
    final receipt = jsonEncode({
      'value': encode(ok.value),
      'warnings': ok.warnings,
    });
    final stamp = utcStamp(clock.nowUtc());
    db.execute(
      'INSERT INTO command_result(library_id,actor_id,operation_id,command_type,command_version,payload_hash,result_version,result_json,committed_at) VALUES(?,?,?,?,1,?,1,?,?)',
      [...key, type, hash, receipt, stamp],
    );
    _checkpoint(CommandPoint.receipt);
    appendEvents(db, meta, stamp, events);
    _checkpoint(CommandPoint.events);
    db.execute('COMMIT');
    _checkpoint(CommandPoint.committed);
    changed();
    if (events.isNotEmpty) {
      try {
        eventsCommitted?.call();
      } catch (_) {
        // A missed wake-up is recoverable from the outbox on reopen.
        // COMMIT already succeeded, so preserve its receipt and result.
      }
    }
    return ok;
  } catch (error) {
    if (db.autocommit) throw const UncertainCommit();
    try {
      db.execute('ROLLBACK');
    } on SqliteException {
      throw const UncertainCommit();
    }
    if (error is FormatException) return _invalid<T>();
    rethrow;
  }
}
