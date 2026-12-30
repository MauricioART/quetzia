import 'package:material_ui/material_ui.dart';

import '../navigation/session.dart';
import 'components.dart';
import 'theme.dart';

class Welcome extends StatefulWidget {
  const Welcome({required this.session, super.key});
  final StudySession session;
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  final _name = TextEditingController();
  final _language = TextEditingController(text: 'Español');
  final _zone = TextEditingController(text: DateTime.now().timeZoneName);
  final _nameFocus = FocusNode();
  @override
  void dispose() {
    _name.dispose();
    _language.dispose();
    _zone.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _create() {
    if (_name.text.trim().isEmpty) _nameFocus.requestFocus();
    widget.session.create(_name.text, (
      language: _language.text.trim(),
      zone: _zone.text.trim(),
      mode: ThemeMode.system,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.session;
    final theme = Theme.of(context);
    final compact =
        MediaQuery.sizeOf(context).width < 900 ||
        MediaQuery.textScalerOf(context).scale(16) > 20;
    final intro = Sheet(
      inverse: true,
      children: [
        const Brand(inverse: true),
        const SizedBox(height: 20),
        const Icon(Icons.wb_sunny_outlined, size: 52, color: Color(0xffffad78)),
        Text(
          'Bienvenido a Quetzia',
          style: theme.textTheme.headlineLarge?.copyWith(
            color: theme.colorScheme.onSecondaryContainer,
          ),
        ),
        const Text(
          'Empieza con una lectura breve. No necesitas cuenta en línea, conexión ni configuración de IA.',
        ),
        const Divider(height: 24),
        const Text('Biblioteca incluida · El viaje del agua'),
        const Text('2 bloques de lectura  /  5 minutos'),
      ],
    );
    final form = Sheet(
      children: [
        if (model.busy) const Notice('Abriendo biblioteca…'),
        if (model.message case final msg?) Notice(msg),
        if (model.profiles.isNotEmpty)
          Text('Elige un perfil', style: theme.textTheme.titleLarge),
        for (final p in model.profiles)
          ActionButton(
            '${p.name} · ${p.pair.library.value.substring(0, 8)}',
            model.busy ? null : () => model.select(p.pair),
            icon: Icons.person_outline,
          ),
        for (final op in model.pending)
          ActionButton(
            'Recuperar alta ${model.pending.indexOf(op) + 1}',
            model.busy ? null : () => model.recover(op),
          ),
        if (model.message != null && model.canRetryOpen)
          ActionButton('Reintentar apertura', model.busy ? null : model.start),
        Text('Nuevo perfil local', style: theme.textTheme.titleLarge),
        const Text('Prototipo · Usa un nombre de ejemplo.'),
        TextField(
          controller: _name,
          focusNode: _nameFocus,
          autofocus: model.profiles.isEmpty,
          enabled: !model.busy,
          decoration: const InputDecoration(labelText: 'Nombre visible'),
        ),
        TextField(
          controller: _language,
          enabled: !model.busy,
          decoration: const InputDecoration(labelText: 'Idioma de estudio'),
        ),
        TextField(
          controller: _zone,
          enabled: !model.busy,
          decoration: const InputDecoration(labelText: 'Zona horaria'),
        ),
        const Text(
          'Se instalará la biblioteca incluida. Importar archivos todavía no está disponible.',
        ),
        ActionButton(
          'Crear perfil',
          model.busy ? null : _create,
          primary: true,
          icon: Icons.arrow_forward_rounded,
        ),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: compact
                  ? Column(children: [intro, const SizedBox(height: 16), form])
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: intro),
                        const SizedBox(width: 24),
                        Expanded(child: form),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
