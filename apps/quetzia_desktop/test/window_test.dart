import 'package:flutter_test/flutter_test.dart';
import 'package:quetzia_desktop/main.dart';

void main() {
  testWidgets('Q1: se entra a Bienvenida sin conexión', (tester) async {
    await tester.pumpWidget(const MainApp());
    await tester.pumpAndSettle();
    expect(find.text('Crear perfil'), findsOneWidget);
  });
}
