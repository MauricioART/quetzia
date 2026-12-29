import 'dart:async';

import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:sqlite3/sqlite3.dart';

enum OpeningIssue implements Exception {
  futureSchema('future_schema', 'use_compatible_app'),
  unknownSchema('unknown_schema'),
  invalidLibrary('invalid_library'),
  uncertain('recovery_required'),
  busy('busy', 'wait'),
  database('sqlite'),
  directory('directory'),
  missing('missing'),
  inUse('in_use', 'wait'),
  filesystem('filesystem'),
  configuration('configuration'),
  backupFailed('backup_failed', 'retry_open'),
  migrationFailed('migration_failed', 'retry_open'),
  readerFailed('reader_failed', 'retry_open');

  const OpeningIssue(this.reason, [this.action = 'preserve']);
  final String reason;
  final String action;

  Err<T> error<T>({String? backup, bool verified = false}) => Err(
    ErrorCode.storageError,
    'Library storage unavailable',
    details: {
      'reason': reason,
      'action': action,
      'retryable': action == 'wait' || action == 'retry_open',
      if (backup != null) 'backup': backup,
      if (backup != null) 'backupVerified': verified,
    },
  );

  static OpeningIssue fromSql(SqliteException error) =>
      switch (error.resultCode) {
        SqlError.SQLITE_BUSY => busy,
        SqlError.SQLITE_CORRUPT || SqlError.SQLITE_NOTADB => invalidLibrary,
        SqlError.SQLITE_READONLY => uncertain,
        _ => database,
      };
}

// Internal synchronous checkpoints. No callback or global state in normal use.
enum OpeningPoint {
  inspect,
  writer,
  beforeCopy,
  reserved,
  copied,
  verified,
  schemaApplied,
  commandsApplied,
  deliveriesApplied,
  navigationApplied,
  commitReturned,
  committed,
  readerReady,
  catalogPrepared,
  catalogPublished,
  profileReserving,
  profileReserved,
  profileActivating,
  profileInstalled,
  profilePrepared,
  profilePromoted,
  profileActivated,
}

final _observerKey = Object();
typedef _Observer = void Function(OpeningPoint);
T observeOpening<T>(_Observer observer, T Function() run) =>
    runZoned(run, zoneValues: {_observerKey: observer});
void checkpoint(OpeningPoint point) =>
    (Zone.current[_observerKey] as _Observer?)?.call(point);
