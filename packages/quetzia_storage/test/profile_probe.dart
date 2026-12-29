import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_storage/src/recovery.dart';
import 'package:quetzia_storage/src/command_writer.dart';

import 'storage_test.dart' as f;

Future<void> main(List<String> args) async {
  final c = ProfileCoordinator(
    root: Directory(args.first),
    clock: f.FixedClock(),
    blockAccess: (_, _) => true,
    resolveEntry: (_, _) async => ProfileEntry.home,
  );
  final mode = args.last;
  if (mode == 'visitBefore' || mode == 'visitAfter') {
    final session = f.value(await c.reopenLast())!;
    final previous = f.value(await session.positionRevision());
    final cut = mode == 'visitBefore'
        ? CommandPoint.receipt
        : CommandPoint.committed;
    await observeCommands(
      (point) {
        if (point == cut) exit(83);
      },
      () => session.rememberBlock(
        (
          pair: session.pair,
          id: EntityId<StudyBlock>(f.id(2)),
          sourceRevision: RevisionId(f.id(8)),
        ),
        OperationId('visit2'),
        expected: previous,
      ),
    );
    throw StateError('Expected interrupted visit');
  }
  if (mode == 'exitWhileOpen') {
    if (f.value(await c.reopenLast()) != null) exit(82);
    throw StateError('Expected selected library');
  }
  if (mode == 'occupied') {
    final result = await c.reopenLast();
    if (result is Err && (result as Err).details['reason'] == 'in_use')
      exit(80);
    throw StateError('Expected contention');
  }
  final bytes = [3, 4, 5];
  final source = mode == 'profileInstalled'
      ? (id: 'local', version: 1, digest: sha256.convert(bytes).toString())
      : null;
  final installer = ProfileCoordinator(
    root: c.root,
    clock: f.FixedClock(),
    loadSource: (_) async => bytes,
  );
  final cut = OpeningPoint.values.byName(mode);
  await observeOpening((point) {
    if (point == cut) {
      if (point == OpeningPoint.catalogPrepared) {
        stdout.writeln('reserved');
        stdin.readLineSync();
      }
      exit(81);
    }
  }, () => installer.createProfile(OperationId('new'), 'New', source: source));
  throw StateError('Cut not reached');
}
