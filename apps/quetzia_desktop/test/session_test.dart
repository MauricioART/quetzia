import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:quetzia_storage/quetzia_storage.dart';
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_desktop/navigation/catalog.dart';
import 'package:quetzia_desktop/navigation/session.dart';

final class FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 12, 29);
}

class ControlledCatalog extends DemoCatalog {
  bool granted = true, block = true, broken = false;
  Completer<void>? pause;
  final started = Completer<void>();
  @override
  bool allows(ProfilePair pair) => granted;
  @override
  bool permits(NavigationBlock b) => block && super.permits(b);
  @override
  Future<List<int>> load(InstalledSource s) async =>
      broken ? [] : super.load(s);
  @override
  Future<Lesson?> resolve(NavigationBlock b) async {
    if (pause != null) {
      if (!started.isCompleted) started.complete();
      await pause!.future;
    }
    return super.resolve(b);
  }
}

const prefs = (language: 'Español', zone: 'UTC', mode: ThemeMode.system);

void main() {
  late Directory root;
  late StudySession app;
  late ControlledCatalog catalog;
  setUp(() async {
    root = Directory.systemTemp.createTempSync('qz10-');
    catalog = ControlledCatalog();
    app = StudySession(root, clock: FixedClock(), catalog: catalog);
    addTearDown(() async {
      await app.signOut();
      app.dispose();
      root.deleteSync(recursive: true);
    });
    await app.start();
  });

  test('Q1: un solo perfil al repetir, con recuperación de alta', () async {
    await app.create(' ', prefs);
    expect(app.message, contains('nombre'));
    catalog.broken = true;
    await app.create('Ana', prefs);
    expect(app.active, isNull);
    expect(app.pending, hasLength(1));
    catalog.broken = false;
    await app.recover(app.pending.single);
    expect(app.name, 'Ana');
    await app.signOut();
    await Future.wait([app.create('Ana', prefs), app.create('Ana', prefs)]);
    expect(app.profiles, hasLength(2));
    expect(app.profiles.first.pair, isNot(app.profiles.last.pair));
  });

  test(
    'Q4: una nueva instancia recupera la posición, pero inicia en Sistema',
    () async {
      await app.create('Ana', prefs);
      app.setTheme(ThemeMode.dark);
      await app.read(Lesson.clouds);
      await app.confirmVisit();
      await app.signOut();
      app.dispose();
      app = StudySession(root, clock: FixedClock(), catalog: catalog);
      await app.start();
      expect(app.name, 'Ana');
      expect(app.preferences.mode, ThemeMode.system);
      expect(await app.read(), isTrue);
      expect(app.lesson, Lesson.clouds);
    },
  );

  test('Q3: el arranque del prototipo permite continuar sin meta', () async {
    await app.create('Ana', prefs);
    expect(app.offer, isNull);
    expect(await app.read(Lesson.clouds), isTrue);
    expect(
      (await app.active!.positionRevision() as Ok<RevisionId?>).value,
      isNull,
    );
    await app.confirmVisit();
    final rev = (await app.active!.positionRevision() as Ok<RevisionId?>).value;
    expect(rev, isNotNull);
    for (var i = 0; i < 2; i++) {
      await app.signOut();
      await app.start();
      expect(
        app.offer,
        isNotNull,
        reason: 'Debe ofrecer el último bloque autorizado sin meta',
      );
      expect(
        (await app.active!.positionRevision() as Ok<RevisionId?>).value,
        rev,
      );
    }
    expect(await app.read(), isTrue);
    expect(app.lesson, Lesson.clouds);
    await app.confirmVisit();
    catalog.block = false;
    expect(await app.read(), isFalse);
    expect(app.lesson, isNull);
    expect(app.offer, isNull);
    expect(app.hasCourse, isTrue);
  });

  test(
    'Q4/Q5: A → B → A conserva el modo y descarta la primera apertura',
    () async {
      await app.create('Ana', prefs);
      final a = app.active!;
      app.setTheme(ThemeMode.dark);
      await app.signOut();
      await app.create('Ana', prefs);
      final b = app.active!;
      expect(app.preferences.mode, ThemeMode.system);
      app.setTheme(ThemeMode.light);
      await app.select(a.pair);
      expect(app.preferences.mode, ThemeMode.dark);
      catalog.pause = Completer<void>();
      final old = app.read(Lesson.clouds);
      await catalog.started.future;
      await app.select(b.pair);
      expect(app.preferences.mode, ThemeMode.light);
      await app.select(a.pair);
      expect(app.active, isNot(same(a)));
      expect(app.preferences.mode, ThemeMode.dark);
      catalog.pause!.complete();
      expect(await old, isFalse);
      expect(app.lesson, isNull);
      expect(app.offer, isNull);
      catalog.granted = false;
      await app.refreshAccess();
      expect(app.active, isNull);
      expect(app.profiles, isEmpty);
    },
  );

  test(
    'Q5: permiso retirado antes de publicar y con lectura visible',
    () async {
      await app.create('Ana', prefs);
      catalog.pause = Completer<void>();
      final old = app.read(Lesson.vapor);
      await catalog.started.future;
      catalog.block = false;
      catalog.pause!.complete();
      expect(await old, isFalse);
      expect(app.lesson, isNull);
      catalog.block = true;
      expect(await app.read(Lesson.vapor), isTrue);
      await app.confirmVisit();
      catalog.block = false;
      await app.refreshAccess();
      expect(app.lesson, isNull);
      expect(app.offer, isNull);
    },
  );

  test(
    'Q6: cancelar una petición pendiente no altera el siguiente destino',
    () async {
      await app.create('Ana', prefs);
      catalog.pause = Completer<void>();
      final old = app.read(Lesson.vapor);
      await catalog.started.future;
      expect(app.loading, isTrue);
      app.cancelRead();
      expect(app.loading, isFalse);
      catalog.pause!.complete();
      expect(await old, isFalse);
      expect(app.lesson, isNull);
      expect(app.needsSave, isFalse);
      expect(await app.read(Lesson.clouds), isTrue);
      await app.confirmVisit();
      expect(app.lesson, Lesson.clouds);
    },
  );

  test('Q6: una visita concurrente no se sobrescribe', () async {
    await app.create('Ana', prefs);
    expect(await app.read(Lesson.vapor), isTrue);
    final s = app.active!;
    await s.rememberBlock(
      Lesson.clouds.reference(s.pair),
      OperationId('other'),
    );
    await app.confirmVisit();
    expect(app.message, contains('cambió'));
    expect(await app.read(), isTrue);
    expect(app.lesson, Lesson.clouds);
  });

  test('Q6: distinguir biblioteca vacía y ocupada, reintentar', () async {
    await app.host.createProfile(OperationId('empty'), 'Vacía');
    final other = StudySession(root);
    addTearDown(() async {
      await other.signOut();
      other.dispose();
    });
    await other.start();
    expect(other.active, isNull);
    expect(other.message, contains('en uso'));
    await app.signOut();
    await other.start();
    expect(other.active, isNotNull);
    expect(other.hasCourse, isFalse);
    expect(await other.read(Lesson.vapor), isFalse);
  });
}
