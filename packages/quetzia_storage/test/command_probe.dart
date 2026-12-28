import 'dart:io';

import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/src/command_writer.dart';
import 'package:quetzia_storage/src/outbox.dart';
import 'package:sqlite3/sqlite3.dart';

import 'storage_test.dart' as f;

// A synthetic owner uses the real transaction with an observable mutation.
Result<int> submit(
  Database db,
  int count, {
  String operation = 'create',
  int start = 400,
  bool reject = false,
}) {
  final meta = CreateCommandMeta(
    libraryId: f.library,
    actorId: f.actor,
    operationId: OperationId(operation),
  );
  return runCommand<int>(
    db: db,
    meta: meta,
    type: 'fixture',
    hash: commandHash('fixture', f.id(5), meta, {'count': count}),
    authorize: () => null,
    apply: (emit) {
      db.execute("UPDATE act_attempt_draft SET draft_version=draft_version+1");
      for (var i = 0; i < count; i++) {
        emit(
          PendingEvent(
            id: EntityId(f.id(start + i)),
            type: 'FixtureSaved',
            version: 1,
            entity: f.attempt,
            revision: RevisionId(f.id(start + 100 + i)),
            predecessor: i == 0 ? null : RevisionId(f.id(start + 99 + i)),
          ),
        );
      }
      if (reject) return Err(ErrorCode.policyBlocked, 'Denied');
      return Ok(count, warnings: ['fixture']);
    },
    encode: (v) => {'count': v},
    decode: (v) => v['count'] as int,
    clock: f.FixedClock(),
    changed: () {},
  );
}

void main(List<String> args) {
  final db = sqlite3.open(args.first, mode: OpenMode.readWrite);
  db.execute('PRAGMA foreign_keys=ON');
  db.execute('PRAGMA journal_mode=WAL');
  db.execute('PRAGMA synchronous=FULL');
  final cut = CommandPoint.values.byName(args[1]);
  observeCommands((point) {
    if (point == cut) exit(80 + cut.index);
  }, () => submit(db, int.parse(args[2])));
  throw StateError('Cut not reached');
}
