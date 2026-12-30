import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart' show ChangeNotifier, ThemeMode;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:quetzia_core/quetzia_core.dart';
import 'package:quetzia_storage/quetzia_storage.dart';

import 'catalog.dart';

typedef Preferences = ({String language, String zone, ThemeMode mode});
typedef Visit = ({
  NavigationBlock block,
  OperationId operation,
  RevisionId? previous,
});

class StudySession extends ChangeNotifier {
  StudySession(Directory root, {DemoCatalog? catalog, Clock? clock})
    : catalog = catalog ?? DemoCatalog() {
    host = this.catalog.coordinator(root, clock ?? DesktopClock());
  }

  final DemoCatalog catalog;
  late final ProfileCoordinator host;
  final _preferences = <EntityId<Profile>, Preferences>{};
  ProfileSession? _active;
  ProfileSession? get active => _active;
  List<ProfileOption> profiles = const [];
  List<OperationId> pending = const [];
  String get name =>
      profiles.where((p) => p.pair == _active?.pair).firstOrNull?.name ??
      'Perfil local';
  Preferences get preferences =>
      _preferences[_active?.pair.profile] ??
      (
        language: 'Español',
        zone: DateTime.now().timeZoneName,
        mode: ThemeMode.system,
      );
  bool canRetryOpen = false;
  bool busy = false;
  bool loading = false;
  bool _disposed = false;
  int _request = 0;
  String? message;
  OperationId? _enrollment;
  String? _enrollingName;
  ResumeCandidate? offer;
  Lesson? lesson;
  Visit? _visit;
  bool saving = false;
  bool get needsSave => _visit != null;
  bool get hasCourse => _active?.entry == ProfileEntry.home;

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  bool _valid(ProfileSession s) =>
      !_disposed && identical(s, _active) && s.isCurrent;

  void _clear() {
    _request++;
    _active = null;
    lesson = null;
    offer = null;
    _visit = null;
    saving = false;
    loading = false;
    profiles = const [];
    pending = const [];
    message = null;
  }

  void setTheme(ThemeMode mode) {
    final s = _active;
    if (s == null || !_valid(s)) return;
    _preferences[s.pair.profile] = (
      language: preferences.language,
      zone: preferences.zone,
      mode: mode,
    );
    _emit();
  }

  String _problem(Err<Object?> failure) {
    if (failure.details['reason'] == 'in_use') {
      return 'Biblioteca en uso. Cierra la otra ventana y vuelve a intentarlo.';
    }
    if (failure.code == ErrorCode.permissionDenied) {
      return 'Acceso no disponible. Elige otro perfil.';
    }
    return 'No se pudo abrir la biblioteca. Revisa el almacenamiento y vuelve a intentarlo.';
  }

  Future<void> _list() async {
    final request = _request;
    final result = await host.listProfiles();
    if (_disposed || request != _request) return;
    switch (result) {
      case Ok(:final value):
        profiles = value.profiles;
        pending = value.pending;
      case Err():
        profiles = const [];
        pending = const [];
        message = _problem(result);
    }
  }

  Future<void> start() => _change(host.reopenLast);

  Future<void> select(ProfilePair pair) {
    final origin = _active;
    if (origin?.pair == pair) return Future.value();
    return _change(
      () => origin == null
          ? host.selectLibrary(pair)
          : host.switchProfile(origin, pair),
    );
  }

  Future<void> signOut() => _change(() async {
    await host.closeSession();
    return Ok<ProfileSession?>(null);
  });

  Future<void> create(String name, Preferences prefs) {
    if (busy || _active != null) return Future.value();
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      canRetryOpen = false;
      message = 'Escribe un nombre para crear el perfil.';
      _emit();
      return Future.value();
    }
    if (trimmed != _enrollingName) _enrollment = null;
    _enrollingName = trimmed;
    final op = _enrollment ??= newOperation();
    return _enroll(
      () => host.createProfile(op, trimmed, source: DemoCatalog.source),
      prefs,
    );
  }

  Future<void> recover(OperationId op) =>
      _enroll(() => host.resumeEnrollment(op), preferences);

  Future<void> _enroll(
    Future<Result<ProfileReceipt>> Function() operation,
    Preferences prefs,
  ) => _change(() async {
    final result = await operation();
    if (result is Err<ProfileReceipt>) {
      return Err<ProfileSession?>(
        result.code,
        result.message,
        details: result.details,
      );
    }
    final pair = (result as Ok<ProfileReceipt>).value.pair;
    _enrollment = null;
    _preferences.putIfAbsent(pair.profile, () => prefs);
    final current = host.session;
    if (current?.pair != pair) {
      message = 'Perfil creado. Selecciónalo para entrar.';
    }
    return Ok<ProfileSession?>(current?.pair == pair ? current : null);
  });

  Future<void> _change(Future<Result<ProfileSession?>> Function() open) async {
    if (busy || _disposed) return;
    busy = true;
    canRetryOpen = false;
    _clear();
    _emit();
    try {
      final result = await open();
      if (_disposed) return;
      if (result is Err<ProfileSession?>) {
        message = _problem(result);
        canRetryOpen = _enrollment == null;
      }
      await _list();
      if (result case Ok(value: final s?) when s.isCurrent && !_disposed) {
        _active = s;
        unawaited(
          s.invalidated.then((_) {
            if (identical(s, _active) && !_disposed) {
              _clear();
              message = 'Acceso finalizado. Elige un perfil.';
              _emit();
              unawaited(_list().then((_) => _emit()));
            }
          }),
        );
        await _refresh(s);
      }
    } finally {
      busy = false;
      _emit();
    }
  }

  int _refreshId = 0;
  Future<void> _refresh(ProfileSession s) async {
    final refreshId = ++_refreshId;
    final result = await s.resumeCandidate();
    if (!_valid(s) || refreshId != _refreshId) return;
    offer = result is Ok<ResumeCandidate?> ? result.value : null;
    if (result is Err<ResumeCandidate?>) {
      message = 'No se pudo consultar la última lectura. Vuelve a intentarlo.';
    }
  }

  Future<void> refreshAccess() async {
    final s = _active;
    host.refreshAccess();
    if (s == null) return;
    if (!_valid(s)) {
      if (identical(s, _active)) {
        _clear();
        message = 'Acceso finalizado. Elige un perfil.';
        _emit();
        await _list();
        _emit();
      }
      return;
    }
    cancelRead();
    final current = lesson;
    if (current != null && !catalog.permits(current.reference(s.pair))) {
      lesson = null;
      _visit = null;
      message = 'Lectura no disponible. Vuelve a Biblioteca.';
    }
    offer = null;
    _emit();
    await _refresh(s);
    _emit();
  }

  /// A new request, even on the same pair, cancels publication of old content.
  Future<bool> read([Lesson? target]) async {
    final s = _active;
    if (s == null || !_valid(s) || !hasCourse || saving || _visit != null) {
      return false;
    }
    final request = ++_request;
    bool current() => request == _request && _valid(s);
    final candidate = offer;
    message = null;
    loading = true;
    _emit();
    try {
      final previous = await s.positionRevision();
      if (!current()) return false;
      if (previous is! Ok<RevisionId?>) {
        message = 'No se pudo consultar la posición. Vuelve a intentarlo.';
        return false;
      }
      NavigationBlock? block = target?.reference(s.pair);
      if (target == null && candidate != null) {
        final result = await s.openCandidate(candidate);
        if (!current()) return false;
        if (result is Ok<NavigationBlock?>) block = result.value;
      }
      if (block != null && catalog.permits(block)) {
        final content = await catalog.resolve(block);
        if (!current()) return false;
        if (content != null &&
            content.reference(s.pair) == block &&
            catalog.permits(block)) {
          lesson = content;
          _visit = (
            block: block,
            operation: newOperation(),
            previous: previous.value,
          );
          return true;
        }
      }
      offer = null;
      lesson = null;
      message = 'Lectura no disponible. Vuelve a Biblioteca.';
      await _refresh(s);
      return false;
    } finally {
      if (current()) {
        loading = false;
        _emit();
      }
    }
  }

  void cancelRead() {
    if (!loading) return;
    _request++;
    loading = false;
    _emit();
  }

  /// Called after the first rendered frame, never for previews or rebuilds.
  Future<void> confirmVisit() async {
    final s = _active;
    final visit = _visit;
    if (s == null || !_valid(s) || visit == null || saving) return;
    saving = true;
    _emit();
    final result = await s.rememberBlock(
      visit.block,
      visit.operation,
      expected: visit.previous,
    );
    if (!_valid(s)) return;
    if (result is Ok<RevisionId>) {
      _visit = null;
      message = null;
    } else if (result is Err<RevisionId>) {
      switch (result.code) {
        case ErrorCode.revisionConflict || ErrorCode.idempotencyConflict:
          _visit = null;
          message = 'La posición cambió. Consulta Hoy antes de continuar.';
        case ErrorCode.permissionDenied:
          _visit = null;
          lesson = null;
          message = 'Lectura no disponible. Vuelve a Biblioteca.';
        default:
          message = 'No se guardó la posición. Puedes reintentar.';
      }
    }
    await _refresh(s);
    if (_valid(s)) {
      saving = false;
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _clear();
    unawaited(host.closeSession());
    super.dispose();
  }
}
