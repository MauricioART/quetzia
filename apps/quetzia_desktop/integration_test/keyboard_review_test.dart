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
    final semantics = tester.ensureSemantics();
    try {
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

      Future<void> activate(String label) async {
        for (var i = 0; i < 28; i++) {
          final f = find.widgetWithText(TextButton, label);
          if (f.evaluate().isNotEmpty &&
              Focus.of(
                tester.element(
                  find.descendant(of: f, matching: find.text(label)).first,
                ),
              ).hasFocus) {
            debugPrint('Keyboard: $label');
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            await settle();
            return;
          }
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
        }
        fail('Control inaccesible: $label');
      }

      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Perfil de prueba');
      await activate('Crear perfil');
      await activate('Ver curso');
      await activate('Estudiar ahora');
      final labels = tester.semantics
          .simulatedAccessibilityTraversal()
          .map((node) => node.label)
          .toList();
      final body = labels.indexWhere(
        (label) => label.contains('El sol calienta'),
      );
      expect(body, greaterThanOrEqualTo(0));
      expect(body, lessThan(labels.indexOf('Siguiente bloque')));
      expect(
        body,
        lessThan(labels.indexOf('Ver por qué')),
        reason: labels.join(' / '),
      );
      expect(
        find.bySemanticsLabel(
          Platform.isWindows ? 'Título de página, Lectura' : 'Lectura',
        ),
        findsOneWidget,
      );
      await activate('Siguiente bloque');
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
      if (Platform.isWindows) {
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'paragraph');
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await settle();
      }
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'whyLink');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle();
      await activate('Detalle');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle();
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'detailLink');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle();
      expect(find.text('Nacen las nubes'), findsOneWidget);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'whyLink');
      if (find.text('Menú').evaluate().isNotEmpty) await activate('Menú');
      await activate('Ajustes');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await settle();
      for (var i = 0; i < 2; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await settle();
      }
      expect(session.preferences.mode, ThemeMode.dark);
      await activate('Volver');
      expect(find.text('Nacen las nubes'), findsOneWidget);
      await session.signOut();
      await session.start();
      await settle();
      if (Platform.isWindows) {
        expect(find.bySemanticsLabel('Título de página, Hoy'), findsOneWidget);
      }
      await activate('Continuar');
      expect(find.text('Nacen las nubes'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      semantics.dispose();
    }
  });
}
