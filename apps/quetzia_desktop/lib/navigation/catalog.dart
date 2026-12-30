import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:quetzia_storage/quetzia_storage.dart';

final class DesktopClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.now().toUtc();
}

OperationId newOperation() {
  final random = Random.secure();
  return OperationId(
    base64Url.encode(List.generate(18, (_) => random.nextInt(256))),
  );
}

enum Lesson {
  vapor(
    'El agua sube',
    'El sol calienta los lagos y los mares. Parte del agua líquida se transforma en vapor y se mezcla con el aire.',
    'El vapor es invisible. La energía del sol permite que el agua pase del estado líquido al gaseoso.',
    'Una toalla al sol se seca aunque el agua no hierva. Ese cambio se llama evaporación.',
  ),
  clouds(
    'Nacen las nubes',
    'Al subir, el aire se enfría. El vapor se transforma en gotas diminutas que, juntas, forman una nube.',
    'Una nube se ve porque sus gotas dispersan la luz. El vapor que había antes era invisible.',
    'El mismo cambio ocurre en la superficie fría de un vaso. El agua del aire se condensa en pequeñas gotas.',
  );

  const Lesson(this.title, this.body, this.reason, this.detail);
  final String title, body, reason, detail;
  NavigationBlock reference(ProfilePair pair) => (
    pair: pair,
    id: EntityId<StudyBlock>('00000000-0000-4000-8000-00000000000${index + 1}'),
    sourceRevision: RevisionId('00000000-0000-4000-8000-000000000001'),
  );
}

/// This catalog is restricted to the two bundled examples in the demo root.
class DemoCatalog {
  static const title = 'El viaje del agua';
  static final _bytes = utf8.encode(
    jsonEncode([
      for (final l in Lesson.values) [l.title, l.body, l.reason, l.detail],
    ]),
  );
  static final InstalledSource source = (
    id: 'water',
    version: 1,
    digest: sha256.convert(_bytes).toString(),
  );

  bool get accountAllowed => true;
  bool allows(ProfilePair pair) => accountAllowed;
  bool permits(NavigationBlock block) =>
      allows(block.pair) &&
      Lesson.values.any((l) => l.reference(block.pair) == block);

  Future<List<int>> load(InstalledSource requested) async =>
      requested == source ? _bytes : const [];

  Future<Lesson?> resolve(NavigationBlock block) async =>
      Lesson.values.where((l) => l.reference(block.pair) == block).firstOrNull;

  ProfileCoordinator coordinator(Directory root, Clock clock) =>
      ProfileCoordinator(
        root: root,
        clock: clock,
        accountAllowed: () => accountAllowed,
        authorize: allows,
        loadSource: load,
        resolveEntry: (_, installed) async =>
            installed == source ? ProfileEntry.home : ProfileEntry.addContent,
        blockAccess: (scope, block) =>
            scope.pair == block.pair && permits(block),
      );
}
