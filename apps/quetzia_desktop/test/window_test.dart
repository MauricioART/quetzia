import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quetzia_desktop/main.dart';
import 'package:quetzia_desktop/navigation/session.dart';
import 'package:quetzia_desktop/presentation/theme.dart';

void main() {
  late Directory root;
  late StudySession app;
  setUp(() async {
    root = Directory.systemTemp.createTempSync('qz10-view-');
    app = StudySession(root);
    await app.start();
    addTearDown(() async {
      await app.signOut();
      app.dispose();
      root.deleteSync(recursive: true);
    });
  });

  Future<void> enter(WidgetTester tester, {double width = 1100}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 850);
    addTearDown(tester.view.reset);
    await tester.runAsync(
      () => app.create('Luna', (
        language: 'Español',
        zone: 'UTC',
        mode: ThemeMode.system,
      )),
    );
    await tester.pumpWidget(MainApp(session: app));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final entry = find.text(label).first;
    await tester.ensureVisible(entry);
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
  }

  testWidgets('Q1: se entra a Bienvenida sin conexión', (tester) async {
    await tester.pumpWidget(MainApp(session: app));
    await tester.pumpAndSettle();
    expect(find.text('Crear perfil'), findsOneWidget);
    await tap(tester, 'Crear perfil');
    expect(find.textContaining('Escribe un nombre'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.textContaining('Importar archivos'), findsOneWidget);
  });

  testWidgets('Q1/Q2: curso, ejemplo y vuelta conservan el filtro', (
    tester,
  ) async {
    await enter(tester);
    await tester.enterText(find.byType(TextField), 'océano');
    await tester.pumpAndSettle();
    await tap(tester, 'Limpiar búsqueda');
    await tester.enterText(find.byType(TextField), 'agua');
    await tester.pumpAndSettle();
    await tap(tester, 'Ver curso');
    await tap(tester, 'Organizar mi estudio');
    await tap(tester, 'Salir sin guardar');
    await tap(tester, 'Volver');
    expect(find.text('agua'), findsOneWidget);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'courseLink');
  });

  testWidgets(
    'Q2: 899, 900, menú, Escape y siete destinos con texto al 200 %',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await enter(tester, width: 899);
      await tap(tester, 'Menú');
      expect(find.text('Cerrar menú'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'menu');
      await tap(tester, 'Menú');
      tester.view.physicalSize = const Size(900, 850);
      await tester.pumpAndSettle();
      expect(find.text('Cerrar menú'), findsNothing);
      for (final label in [
        'Hoy',
        'Plan',
        'Progreso',
        'Mapa',
        'Tutor',
        'Ajustes',
        'Biblioteca',
      ]) {
        await tap(tester, label);
        expect(find.text(label), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      }
      tester.view.physicalSize = const Size(400, 800);
      await tester.pumpAndSettle();
      await tap(tester, 'Menú');
      await tap(tester, 'Ajustes');
      expect(find.text('Apariencia'), findsOneWidget);
    },
  );

  testWidgets('Q4: el brillo del sistema solo cambia Sistema', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await enter(tester);
    Color accent() =>
        Theme.of(tester.element(find.byType(Scaffold))).colorScheme.primary;
    await tap(tester, 'Ajustes');
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(accent(), mint);
    await tap(tester, 'Claro');
    expect(accent(), teal);
    await tap(tester, 'Oscuro');
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(accent(), mint);
    await tap(tester, 'Sistema');
    expect(accent(), teal);
  });

  testWidgets(
    'Q5: la vista y la semántica descartan la búsqueda al cambiar de perfil',
    (tester) async {
      await enter(tester);
      final first = app.active!.pair;
      await tester.enterText(find.byType(TextField), 'privado-A');
      await tester.pumpAndSettle();
      expect(find.text('privado-A'), findsOneWidget);
      await tester.runAsync(() async {
        await app.signOut();
        await app.create('Perfil B', (
          language: 'Español',
          zone: 'UTC',
          mode: ThemeMode.light,
        ));
      });
      await tester.pumpAndSettle();
      expect(find.text('privado-A'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('privado-A|Luna')), findsNothing);
      expect(find.textContaining('Perfil B'), findsOneWidget);
      await tester.runAsync(() => app.select(first));
      await tester.pumpAndSettle();
      expect(find.text('privado-A'), findsNothing);
      expect(find.textContaining('Luna'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Perfil B')), findsNothing);
    },
  );

  test('Q4: contraste de texto, selección y foco en las dos paletas', () {
    double ratio(Color a, Color b) {
      final values = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (values.last + .05) / (values.first + .05);
    }

    for (final brightness in Brightness.values) {
      final t = appearance(brightness);
      final c = t.colorScheme;
      for (final pair in [
        (c.surface, c.onSurface),
        (c.surface, c.onSurfaceVariant),
        (c.primary, c.onPrimary),
        (c.primaryContainer, c.onPrimaryContainer),
        (c.secondaryContainer, c.onSecondaryContainer),
        (t.scaffoldBackgroundColor, c.primary),
      ]) {
        expect(ratio(pair.$1, pair.$2), greaterThanOrEqualTo(4.5));
      }
    }
  });
}
