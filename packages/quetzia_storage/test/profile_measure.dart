import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';

import 'storage_test.dart' as f;

/// Exercise real empty libraries. Report process-cold and process-warm times,
/// excluding process launch. This does not clear the filesystem cache.
Future<void> main(List<String> args) async {
  if (args.isNotEmpty) {
    final c = ProfileCoordinator(
      root: Directory(args.first),
      clock: f.FixedClock(),
    );
    for (final run in ['cold', 'warm']) {
      final timer = Stopwatch()..start();
      final catalog = f.value(await c.listProfiles());
      final list = timer.elapsedMicroseconds;
      final session = f.value(await c.reopenLast());
      timer.stop();
      if (session == null ||
          session.pair != catalog.selected ||
          catalog.profiles.length != int.parse(args.last))
        throw StateError('Unexpected pair or count');
      stdout.writeln(
        'profiles=${args.last} $run list_us=$list open_us=${timer.elapsedMicroseconds - list}',
      );
      await c.closeSession();
    }
    return;
  }
  final root = Directory.systemTemp.createTempSync('startup-');
  final c = ProfileCoordinator(root: root, clock: f.FixedClock());
  try {
    for (var i = 1; i <= 100; i++) {
      f.value(await c.createProfile(OperationId('p$i'), 'Local $i'));
      await c.closeSession();
      if (i == 1 || i == 100) {
        final dart = p.join(
          p.dirname(Platform.resolvedExecutable),
          Platform.isWindows ? 'dart.exe' : 'dart',
        );
        final result = await Process.run(dart, [
          '--suppress-analytics',
          'run',
          'test/profile_measure.dart',
          root.path,
          '$i',
        ]);
        if (result.exitCode != 0) throw StateError(result.stderr.toString());
        stdout.write(result.stdout);
      }
    }
  } finally {
    await c.closeSession();
    root.deleteSync(recursive: true);
  }
}
