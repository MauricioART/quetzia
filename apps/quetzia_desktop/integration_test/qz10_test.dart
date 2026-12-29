import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quetzia_desktop/main.dart';
import 'package:quetzia_desktop/navigation/session.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('QZ-10: alta, lectura, explicación, tema y reapertura sin meta', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('qz10-window-');
    final session = StudySession(root);
    addTearDown(() async {
      await session.signOut();
      session.dispose();
      await root.delete(recursive: true);
    });
    await session.start();
    final scale = ValueNotifier<double>(1);
    addTearDown(scale.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder<double>(
        valueListenable: scale,
        builder: (context, factor, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(factor)),
          child: child!,
        ),
        child: MainApp(session: session),
      ),
    );
    Future<void> settle() async {
      for (var n = 0; n < 200; n++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (!session.busy &&
            !session.saving &&
            !session.loading &&
            !session.needsSave) {
          break;
        }
      }
      await tester.pumpAndSettle();
      expect(session.message, isNull);
    }

    Future<void> tap(String label) async {
      final entry = find.text(label).first;
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await settle();
    }

    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Perfil de prueba');
    await tap('Crear perfil');
    await tap('Ver curso');
    await tap('Estudiar ahora');
    await tap('Siguiente bloque');
    scale.value = 2;
    await settle();
    expect(
      MediaQuery.textScalerOf(tester.element(find.text('Nacen las nubes')))
          .scale(16),
      32,
    );
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'title');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await settle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'whyLink');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle();
    await tap('Detalle');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'detailLink');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle();
    expect(find.text('Nacen las nubes'), findsOneWidget);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'whyLink');
    if (find.text('Menú').evaluate().isNotEmpty) await tap('Menú');
    await tap('Ajustes');
    await tap('Oscuro');
    expect(session.preferences.mode, ThemeMode.dark);
    await tap('Volver');
    expect(find.text('Nacen las nubes'), findsOneWidget);
    await session.signOut();
    await session.start();
    await settle();
    await tap('Continuar');
    expect(find.text('Nacen las nubes'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
