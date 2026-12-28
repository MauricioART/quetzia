import 'dart:io';

import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_storage/quetzia_storage.dart';

import 'storage_test.dart' as fixture;

// Exercise the OS lock in a different process, including ungraceful shutdown.
Future<void> main(List<String> args) async {
  final result = await LibraryStore.open(
    directory: Directory(args.first),
    profile: fixture.profile,
    library: fixture.library,
    learner: fixture.learner,
    actor: fixture.actor,
    clock: fixture.FixedClock(),
  );
  if (args.last == 'locked') {
    if (result is! Err<LibraryStore> || result.details['reason'] != 'in_use')
      exit(1);
    return;
  }
  final store = fixture.value(result);
  final state = fixture
      .value(await store.read(fixture.request, fixture.context))
      .value;
  if (state.draft?.payload != 'saved' ||
      state.omissions != 1 ||
      state.consent != false ||
      state.decision != 'accepted' ||
      state.submission != fixture.id(9))
    exit(2);
  exit(0);
}
