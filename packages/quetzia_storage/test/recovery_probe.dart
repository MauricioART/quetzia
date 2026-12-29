import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_storage/src/recovery.dart';
import 'package:sqlite3/sqlite3.dart';

import 'migration_test.dart' as m;

// Shared with the parent. Exit 71–77 identifies the exact cut reached.
const cuts = [
  OpeningPoint.reserved,
  OpeningPoint.verified,
  OpeningPoint.schemaApplied,
  OpeningPoint.commandsApplied,
  OpeningPoint.deliveriesApplied,
  OpeningPoint.navigationApplied,
  OpeningPoint.committed,
];

void main(List<String> args) async {
  final dir = Directory(args.first);
  final mode = args.last;
  if (mode == 'future' || mode == 'wal') {
    final db = sqlite3.open(
      p.join(dir.path, 'library.db'),
      mode: OpenMode.readWrite,
    );
    db.execute('PRAGMA journal_mode=WAL');
    db.execute('PRAGMA wal_autocheckpoint=0');
    db.execute('BEGIN');
    db.execute("UPDATE act_attempt_draft SET payload_ref='wal-sentinel'");
    if (mode == 'future') db.userVersion = 6;
    db.execute('COMMIT');
    // Leave committed changes in the WAL without closing the last connection.
    exit(70);
  }
  if (mode == 'locked') {
    final failed = await m.open(dir);
    if (failed is Err<LibraryStore> &&
        failed.details['reason'] == 'in_use' &&
        failed.details['action'] == 'wait')
      exit(75);
    exit(1);
  }
  final cut = OpeningPoint.values.byName(mode);
  await observeOpening((point) {
    if (point == cut) exit(71 + cuts.indexOf(cut));
  }, () => m.open(dir));
  throw StateError('cut not reached');
}
