import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_contracts/quetzia_contracts.dart';

final class FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 12, 29);
}

void main() {
  late Directory root;
  setUp(() {
    root = Directory.systemTemp.createTempSync('qz10-');
    addTearDown(() => root.deleteSync(recursive: true));
  });

  test('Q3: el arranque del prototipo permite continuar sin meta', () async {
    final bytes = [1, 2];
    final source = (
      id: "demo",
      version: 1,
      digest: sha256.convert(bytes).toString(),
    );
    final host = ProfileCoordinator(
      root: root,
      clock: FixedClock(),
      loadSource: (_) async => bytes,
      blockAccess: (scope, b) => scope.pair == b.pair,
    );
    addTearDown(host.closeSession);
    expect(
      await host.createProfile(OperationId('first'), 'Ana', source: source),
      isA<Ok<ProfileReceipt>>(),
    );
    final session = host.session!;
    final block = (
      pair: session.pair,
      id: EntityId<StudyBlock>('00000000-0000-4000-8000-000000000002'),
      sourceRevision: RevisionId('00000000-0000-4000-8000-000000000001'),
    );
    expect(
      await session.rememberBlock(block, OperationId('read')),
      isA<Ok<RevisionId>>(),
    );
    await host.closeSession();
    await host.reopenLast();
    final result =
        await host.session!.resumeCandidate() as Ok<ResumeCandidate?>;
    expect(
      result.value,
      isNotNull,
      reason: 'Debe ofrecer el último bloque autorizado sin meta',
    );
  });
}
