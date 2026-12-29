import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:quetzia_storage/quetzia_storage.dart';

import 'navigation/session.dart';
import 'presentation/theme.dart';
import 'presentation/window.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // A separate demo root allows a process restart without touching product data.
  final root = Directory('${desktopProfileRoot().path}-Quetzia-006-A');
  final session = StudySession(root);
  runApp(MainApp(session: session));
  session.start();
}

class MainApp extends StatelessWidget {
  const MainApp({required this.session, super.key});
  final StudySession session;
  static final _light = appearance(Brightness.light);
  static final _dark = appearance(Brightness.dark);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) => MaterialApp(
      title: 'Quetzia',
      debugShowCheckedModeBanner: false,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: _light,
      darkTheme: _dark,
      themeMode: session.preferences.mode,
      themeAnimationDuration: Duration.zero,
      home: FocusTraversalGroup(
        policy: WidgetOrderTraversalPolicy(),
        child: StudyWindow(key: ObjectKey(session.active), session: session),
      ),
    ),
  );
}
