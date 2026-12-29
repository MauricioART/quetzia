import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../navigation/catalog.dart';
import '../navigation/session.dart';
import 'theme.dart';

enum Destination {
  today('Hoy', Icons.wb_sunny_outlined),
  library('Biblioteca', Icons.local_library_outlined),
  plan('Plan', Icons.calendar_today_outlined),
  progress('Progreso', Icons.bar_chart_rounded),
  map('Mapa', Icons.hub_outlined),
  tutor('Tutor', Icons.forum_outlined),
  settings('Ajustes', Icons.tune_rounded),
  course('El viaje del agua', Icons.water_drop_outlined),
  organize('Organizar mi estudio', Icons.event_note_outlined),
  reading('Lectura', Icons.menu_book_outlined),
  why('Explicación', Icons.lightbulb_outline),
  detail('En detalle', Icons.info_outline),
  profiles('Perfiles', Icons.person_outline);

  const Destination(this.label, this.icon);
  final String label;
  final IconData icon;
}

typedef ReturnPoint = ({Destination page, String control, double offset});

class StudyWindow extends StatefulWidget {
  const StudyWindow({super.key, required this.session});
  final StudySession session;

  @override
  State<StudyWindow> createState() => _StudyWindowState();
}

class _StudyWindowState extends State<StudyWindow> {
  StudySession get model => widget.session;
  final _scroll = ScrollController();
  final _search = TextEditingController();
  final _nodes = <String, FocusNode>{};
  final _history = <ReturnPoint>[];
  late Destination _page;
  bool _menu = false;
  bool? _wide;
  int _generation = 0;

  FocusNode _node(String key) =>
      _nodes.putIfAbsent(key, () => FocusNode(debugLabel: key));

  @override
  void initState() {
    super.initState();
    _page = model.offer != null ? Destination.today : Destination.library;
    widget.session.addListener(_checkReading);
    if (model.active != null) _restore('title');
  }

  @override
  void dispose() {
    widget.session.removeListener(_checkReading);
    for (final node in _nodes.values) {
      node.dispose();
    }
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  static const _reading = {
    Destination.reading,
    Destination.why,
    Destination.detail,
  };
  void _checkReading() {
    if (model.lesson != null || model.active == null) return;
    _history.removeWhere((r) => _reading.contains(r.page));
    if (_reading.contains(_page)) {
      _page = Destination.library;
      _restore('title');
    }
  }

  void _restore(String key, [double? offset]) {
    final generation = ++_generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _generation || model.active == null) return;
      if (_scroll.hasClients && offset != null) {
        _scroll.jumpTo(offset.clamp(0.0, _scroll.position.maxScrollExtent));
      }
      final requested = _node(key);
      final node = requested.context != null ? requested : _node('title');
      node.requestFocus();
      if (node.context case final target?) {
        Scrollable.ensureVisible(
          target,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
        Scrollable.ensureVisible(
          target,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        );
      }
    });
  }

  void _go(Destination next, String origin) {
    model.cancelRead();
    if (next == _page) {
      setState(() => _menu = false);
      _restore('title');
      return;
    }
    _history.add((
      page: _page,
      control: origin,
      offset: _scroll.hasClients ? _scroll.offset : 0,
    ));
    setState(() {
      _page = next;
      _menu = false;
    });
    _restore('title', 0);
  }

  void _back() {
    if (_menu) {
      setState(() => _menu = false);
      _restore('menu');
      return;
    }
    if (_history.isEmpty) return;
    model.cancelRead();
    final previous = _history.removeLast();
    setState(() => _page = previous.page);
    _restore(previous.control, previous.offset);
  }

  Future<void> _open(String origin, [Lesson? target]) async {
    if (!await model.read(target) || !mounted) return;
    // Older blocks must never be rebound to the newly loaded material.
    _history.removeWhere((r) => _reading.contains(r.page));
    if (_page == Destination.reading) {
      _restore('title', 0);
    } else {
      _go(Destination.reading, origin);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _page == Destination.reading) {
        unawaited(model.confirmVisit());
      }
    });
  }

  Widget _button(
    String id,
    String label,
    VoidCallback? run, {
    IconData? icon,
    bool primary = false,
    bool selected = false,
    bool inverse = false,
  }) => ActionButton(
    label,
    run,
    focus: _node(id),
    icon: icon,
    primary: primary,
    selected: selected,
    inverse: inverse,
  );

  Widget _navigation(bool wide) {
    final selected = switch (_page) {
      Destination.course ||
      Destination.reading ||
      Destination.why ||
      Destination.detail => Destination.library,
      Destination.organize => Destination.plan,
      _ => _page,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final d in Destination.values.take(7))
          _button(
            d.name,
            d.label,
            () => _go(d, wide ? d.name : 'menu'),
            icon: d.icon,
            selected: selected == d,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (model.active == null) return Welcome(session: model);
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;
    if (_wide != wide && _menu) {
      _menu = false;
      _restore(wide ? _page.name : 'menu');
    }
    _wide = wide;
    final showPanel =
        wide &&
        MediaQuery.textScalerOf(context).scale(16) < 24 &&
        (_page == Destination.why || _page == Destination.detail);
    final hasReturn = _history.isNotEmpty;
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _back},
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: EdgeInsets.all(width < 560 ? 12 : 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1260),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 16,
                      children: [
                        const Brand(),
                        _button(
                          'profile',
                          '${model.name} · Biblioteca personal',
                          () => _go(Destination.profiles, 'profile'),
                          icon: Icons.account_circle_outlined,
                        ),
                        if (model.offer != null &&
                            _page != Destination.today &&
                            !_reading.contains(_page))
                          _button(
                            'resume',
                            'Retomar',
                            () => _open('resume'),
                            icon: Icons.play_arrow_rounded,
                          ),
                        if (!wide)
                          _button('menu', _menu ? 'Cerrar menú' : 'Menú', () {
                            setState(() => _menu = !_menu);
                            _restore(_menu ? 'today' : 'menu');
                          }, icon: Icons.menu),
                      ],
                    ),
                    const Divider(height: 32),
                    if (!wide && _menu) _navigation(false),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (wide) ...[
                          SizedBox(width: 222, child: _navigation(true)),
                          const SizedBox(width: 24),
                        ],
                        Expanded(
                          child: FocusTraversalGroup(
                            policy: ReadingOrderTraversalPolicy(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (hasReturn)
                                  _button(
                                    'back',
                                    'Volver',
                                    _back,
                                    icon: Icons.arrow_back,
                                  ),
                                Focus(
                                  focusNode: _node('title'),
                                  child: Builder(
                                    builder: (context) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          width: 3,
                                          color: Focus.of(context).hasFocus
                                              ? theme.colorScheme.primary
                                              : Colors.transparent,
                                        ),
                                      ),
                                      child: Semantics(
                                        header: true,
                                        child: Text(
                                          _page.label,
                                          style: theme.textTheme.headlineLarge,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                if (model.message case final msg?) Notice(msg),
                                if (model.loading)
                                  const Notice('Abriendo lectura…'),
                                if (model.saving)
                                  const Notice('Guardando posición…'),
                                if (model.needsSave &&
                                    !model.saving &&
                                    model.message != null)
                                  _button(
                                    'retry',
                                    'Reintentar guardado',
                                    model.confirmVisit,
                                  ),
                                if (showPanel)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _lessonText(model.lesson!),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(child: _content()),
                                    ],
                                  )
                                else
                                  _content(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _lessonText(Lesson l) => Sheet(
    children: [
      Text(
        'BLOQUE ${l.index + 1} DE 2',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      Text(l.title, style: Theme.of(context).textTheme.titleLarge),
      Text(l.body, style: Theme.of(context).textTheme.bodyLarge),
    ],
  );

  Widget _content() {
    final t = Theme.of(context).textTheme;
    final l = model.lesson;
    switch (_page) {
      case Destination.today:
        if (model.offer != null) {
          return Sheet(
            inverse: true,
            children: [
              Text(
                'Tu última lectura',
                style: t.titleLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSecondaryContainer,
                ),
              ),
              const Text(
                'Retoma el último bloque disponible de tu biblioteca.',
              ),
              _button(
                'continue',
                'Continuar',
                () => _open('continue'),
                icon: Icons.play_arrow,
                primary: true,
                inverse: true,
              ),
            ],
          );
        }
        if (!model.hasCourse) return _empty();
        return Sheet(
          children: [
            const Text(
              'Todavía no elegiste una meta. Puedes seguir leyendo a tu ritmo.',
            ),
            _button(
              'goal',
              'Elegir meta',
              () => _go(Destination.organize, 'goal'),
              primary: true,
            ),
            _button(
              'books',
              'Ver biblioteca',
              () => _go(Destination.library, 'books'),
            ),
          ],
        );
      case Destination.library:
        if (!model.hasCourse) return _empty();
        return Sheet(
          children: [
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Buscar cursos',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            if (DemoCatalog.title.toLowerCase().contains(
              _search.text.trim().toLowerCase(),
            )) ...[
              const Icon(Icons.water_drop_outlined, size: 36),
              Text(DemoCatalog.title, style: t.titleLarge),
              const Text(
                'Ciencias naturales   ·   2 bloques   ·   Sin conexión',
              ),
              _button(
                'courseLink',
                'Ver curso',
                () => _go(Destination.course, 'courseLink'),
                icon: Icons.arrow_forward,
                primary: true,
              ),
            ] else ...[
              const Text('No hay cursos con ese título.'),
              _button(
                'clear',
                'Limpiar búsqueda',
                () => setState(_search.clear),
              ),
            ],
          ],
        );
      case Destination.course:
        return Sheet(
          children: [
            Text('Del mar a las nubes', style: t.titleLarge),
            const Text(
              'Descubre cómo cambia el agua al calentarse y enfriarse. Puedes leer los dos bloques sin conexión. El curso de ejemplo no incluye evaluación.',
            ),
            _button(
              'study',
              'Estudiar ahora',
              () => _open('study', Lesson.vapor),
              icon: Icons.menu_book_outlined,
              primary: true,
            ),
            _button(
              'organize',
              'Organizar mi estudio',
              () => _go(Destination.organize, 'organize'),
            ),
          ],
        );
      case Destination.organize:
        return Sheet(
          children: [
            Text('Vista de ejemplo', style: t.titleLarge),
            const Text('Meta sugerida · Explicar cómo se forma una nube.'),
            const Text(
              'Tiempo estimado · 5 minutos. Primero la evaporación, después la condensación.',
            ),
            const Text(
              'Puedes salir sin guardar. El planificador aún no está disponible.',
            ),
            _button('exit', 'Salir sin guardar', _back, primary: true),
          ],
        );
      case Destination.reading:
        if (l == null) return _empty();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _lessonText(l),
            Wrap(
              children: [
                _button(
                  'whyLink',
                  'Ver por qué',
                  () => _go(Destination.why, 'whyLink'),
                  icon: Icons.lightbulb_outline,
                ),
                if (l == Lesson.vapor)
                  _button(
                    'next',
                    'Siguiente bloque',
                    model.saving ? null : () => _open('next', Lesson.clouds),
                    primary: true,
                  )
                else
                  _button(
                    'finish',
                    'Volver a Biblioteca',
                    () => _go(Destination.library, 'finish'),
                    primary: true,
                  ),
              ],
            ),
          ],
        );
      case Destination.why:
      case Destination.detail:
        if (l == null) return _empty();
        return Sheet(
          children: [
            Text(
              _page == Destination.why ? l.reason : l.detail,
              style: t.bodyLarge,
            ),
            if (_page == Destination.why)
              _button(
                'detailLink',
                'Detalle',
                () => _go(Destination.detail, 'detailLink'),
                primary: true,
              ),
            _button('close', 'Cerrar', _back, icon: Icons.close),
          ],
        );
      case Destination.settings:
        return Sheet(
          children: [
            Text('Apariencia', style: t.titleLarge),
            const Text(
              'Recordamos tu elección para este perfil mientras Quetzia esté abierto. Sistema sigue la apariencia del equipo.',
            ),
            RadioGroup<ThemeMode>(
              groupValue: model.preferences.mode,
              onChanged: (value) {
                if (value != null) model.setTheme(value);
              },
              child: Column(
                children: [
                  for (final mode in ThemeMode.values)
                    RadioListTile<ThemeMode>(
                      value: mode,
                      title: Text(switch (mode) {
                        ThemeMode.system => 'Sistema',
                        ThemeMode.light => 'Claro',
                        ThemeMode.dark => 'Oscuro',
                      }),
                    ),
                ],
              ),
            ),
            Text(
              'Idioma de estudio · ${model.preferences.language}  /  Zona · ${model.preferences.zone}',
            ),
          ],
        );
      case Destination.profiles:
        return Sheet(
          children: [
            for (final p in model.profiles)
              _button(
                'profile-${p.pair.profile.value}',
                '${p.name} · ${p.pair.library.value.substring(0, 8)}',
                p.pair == model.active?.pair
                    ? _back
                    : () => model.select(p.pair),
                selected: p.pair == model.active?.pair,
              ),
            _button(
              'new',
              'Cambiar o crear perfil',
              model.signOut,
              icon: Icons.person_add_outlined,
            ),
          ],
        );
      default:
        return Sheet(
          children: [
            Text(
              '${_page.label} aún no está disponible en este prototipo. Puedes estudiar sin conexión desde Biblioteca.',
            ),
            _button('return', 'Regresar', _back, primary: true),
          ],
        );
    }
  }

  Widget _empty() => Sheet(
    children: [
      const Text(
        'Esta biblioteca está vacía. La importación estará disponible en otra entrega.',
      ),
      _button('other', 'Elegir otro perfil', model.signOut),
    ],
  );
}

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
        if (model.message != null)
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

class Brand extends StatelessWidget {
  const Brand({super.key, this.inverse = false});
  final bool inverse;
  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 10,
    children: [
      Icon(
        Icons.spa_rounded,
        size: 32,
        color: inverse ? mint : Theme.of(context).colorScheme.primary,
      ),
      Text(
        'Quetzia',
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: inverse
              ? Colors.white
              : Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ],
  );
}

class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.children, this.inverse = false});
  final List<Widget> children;
  final bool inverse;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: inverse
          ? theme.colorScheme.secondaryContainer
          : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: DefaultTextStyle(
          style: theme.textTheme.bodyMedium!.copyWith(
            color: inverse
                ? theme.colorScheme.onSecondaryContainer
                : theme.colorScheme.onSurface,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: children,
          ),
        ),
      ),
    );
  }
}

class Notice extends StatelessWidget {
  const Notice(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(message),
    ),
  );
}
