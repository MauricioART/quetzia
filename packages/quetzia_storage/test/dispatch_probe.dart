import 'dart:io';

import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_storage/src/dispatch.dart';
import 'package:quetzia_storage/src/outbox.dart';

import 'storage_test.dart' as f;

Future<LibraryStore> start(
  Directory dir,
  List<Subscription> consumers, {
  int pageSize = 1,
}) async => f.value(
  await LibraryStore.open(
    directory: dir,
    profile: f.profile,
    library: f.library,
    learner: f.learner,
    actor: f.actor,
    clock: f.FixedClock(),
    dispatch: DispatchConfig(consumers, pageSize: pageSize),
  ),
);

PendingEvent effect(LocalEnvelope event, int offset) => PendingEvent(
  id: EntityId(f.id(offset + event.seq)),
  type: 'Effect',
  version: 1,
  entity: event.entity,
  revision: event.revision,
);

Subscription local(String name, int offset) => Subscription(
  id: name,
  versions: {
    'FixtureSaved': {1},
  },
  authorize: (scope, identity) =>
      scope.actor == f.actor && identity.entity.value == f.attempt.value,
  apply: (event, tx) {
    tx.emit(effect(event, offset));
    return Ok(true);
  },
);

Future<void> main(List<String> args) async {
  final cut = DeliveryPoint.values.byName(args.last);
  await observeDelivery(
    (point) {
      if (point == cut) exit(90 + point.index);
    },
    () async {
      final store = await start(Directory(args.first), [local('first', 1000)]);
      await store.resumeDeliveries();
      await store.close();
    },
  );
  throw StateError('Missing cut');
}
