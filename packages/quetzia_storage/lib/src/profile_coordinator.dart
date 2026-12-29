part of '../quetzia_storage.dart';

typedef ProfilePair = ({EntityId<Profile> profile, LibraryId library});
typedef InstalledSource = ({String id, int version, String digest});
typedef ProfileReceipt = ({
  ProfilePair pair,
  InstalledSource? source,
  int version,
});
typedef ProfileOption = ({ProfilePair pair, String name, String label});
typedef ProfileCatalog = ({
  List<ProfileOption> profiles,
  List<OperationId> pending,
  ProfilePair? selected,
});

enum ProfileEntry { addContent, chooseGoal, home }

final class ProfileSession {
  ProfileSession._(this.pair, this.store, this.entry, this._blockAccess);
  final BlockAccess? _blockAccess;
  final ProfilePair pair;
  final LibraryStore store;
  final ProfileEntry entry;
  final _retired = Completer<void>();

  /// Drop UI state when this completes, even on a return to the same pair.
  Future<void> get invalidated => _retired.future;
  bool get isCurrent => !_retired.isCompleted && store._guard<void>() == null;
  QueryContext<EntityId<Profile>> get context => QueryContext(
    libraryId: pair.library,
    context: pair.profile,
    learnerId: store._learner,
    asOf: store._clock.nowUtc(),
    view: QueryView.current,
  );
}

bool _validSource(InstalledSource? source) =>
    source == null ||
    (source.id.trim().isNotEmpty &&
        source.version > 0 &&
        RegExp(r'^[a-f0-9]{64}$').hasMatch(source.digest));

/// One coordinator per desktop account. Only trusted composition supplies
/// the root, identity policy, content catalog and consumer configuration.
final class ProfileCoordinator {
  ProfileCoordinator({
    required this.root,
    required this.clock,
    this.loadSource,
    this.resolveEntry,
    this.dispatch,
    this.dispatchFor,
    this.blockAccess,
    bool Function(ProfilePair)? authorize,
    bool Function()? accountAllowed,
    RevisionId Function()? generateId,
  }) : _authorize = authorize ?? ((_) => true),
       _accountAllowed = accountAllowed ?? (() => true),
       _generateId = generateId ?? _revision;

  final Directory root;
  final Clock clock;

  /// Resolve only a pinned entry of the trusted offline catalog.
  final Future<List<int>> Function(InstalledSource)? loadSource;

  /// Read current content and goals without starting work or retaining the
  /// provisional store. Called again on every successful open.
  final Future<ProfileEntry> Function(LibraryStore, InstalledSource?)?
  resolveEntry;
  final DispatchConfig? dispatch;
  final BlockAccess? blockAccess;

  /// Bind effects to the original pair rather than looking up a later session.
  final DispatchConfig Function(ProfilePair)? dispatchFor;
  final bool Function(ProfilePair) _authorize;
  final bool Function() _accountAllowed;
  final RevisionId Function() _generateId;
  String _next() => _generateId().value;

  static final _roots = <String>{};
  Future<void> _tail = Future.value();
  ProfileSession? _session;
  Future<void>? _retiring;
  LibraryStore? _draining;
  ProfilePair? _opening;
  bool _switching = false;
  // Changing the epoch cancels queued activations, including a resolver
  // that completes after a close or a transient loss of access.
  int _epoch = 0;
  int _turn = 0;
  ProfileSession? get session {
    final current = _session;
    return current != null && current.isCurrent ? current : null;
  }

  /// The host calls this immediately when its account permissions change.
  void refreshAccess() {
    final opening = _opening;
    if (opening != null && !_allowed(opening)) _epoch++;
    _draining?._authorized();
    _session?.store._authorized();
  }

  Future<T> _queue<T>(Future<T> Function() work) {
    final next = _tail.then((_) => work());
    _tail = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  Future<void> closeSession() {
    _epoch++;
    final closing = _session?.store.close() ?? _retiring;
    return _queue(() async {
      await closing;
    });
  }

  /// Reserve synchronously so a second request cannot select a different
  /// destination between the close and the new activation.
  Future<Result<ProfileSession>> switchProfile(
    ProfileSession origin,
    ProfilePair target,
  ) {
    if (_switching || !identical(_session, origin))
      return Future.value(_expired());
    if (!origin.isCurrent) return Future.value(_denied());
    if (target == origin.pair) return Future.value(Ok(origin));
    _switching = true;
    _epoch++;
    final closing = origin.store.close();
    return _withRegistry<ProfileSession>((registry, paths) async {
      if (registry == null) return _denied();
      return _select(registry, paths, target);
    }, drain: closing).whenComplete(() {
      _switching = false;
    });
  }

  Err<T> _expired<T>() => Err(ErrorCode.invalidState, 'Session changed');

  bool _allowed(ProfilePair pair) {
    try {
      return _accountAllowed() && _authorize(pair);
    } catch (_) {
      return false;
    }
  }

  Err<T> _denied<T>() => Err(ErrorCode.permissionDenied, 'Profile unavailable');
  Err<T> _active<T>() =>
      Err(ErrorCode.invalidState, 'Close the current session first');

  Future<Result<T>> _withRegistry<T>(
    Future<Result<T>> Function(_ProfileRegistry?, _LibraryPaths) work, {
    bool create = false,
    bool readOnly = false,
    Future<void>? drain,
  }) {
    if (_switching && drain == null) return Future.value(_expired<T>());
    final requested = _epoch;
    return _queue(() async {
      try {
        final closing = drain ?? _retiring;
        if (closing != null) await closing;
        if (requested != _epoch) return _expired<T>();
        _turn = requested;
        if (!_accountAllowed()) return _denied<T>();
        if (!p.isAbsolute(root.path)) throw OpeningIssue.directory;
        _checkType(root.path, FileSystemEntityType.directory);
        if (!root.existsSync()) {
          if (!create) return await work(null, _LibraryPaths(root));
          root.createSync(recursive: true);
        }
        final paths = _LibraryPaths(Directory(root.resolveSymbolicLinksSync()));
        final key = Platform.isWindows
            ? paths.root.path.toLowerCase()
            : paths.root.path;
        if (!_roots.add(key)) throw OpeningIssue.inUse;
        RandomAccessFile? lock;
        _ProfileRegistry? registry;
        try {
          _checkDatabase(paths.registry);
          if (!File(paths.registry).existsSync() && !create) {
            if (paths.hasMaterial) throw OpeningIssue.uncertain;
            return await work(null, paths);
          }
          if (!readOnly) {
            _safeFile(paths.lock);
            lock = File(paths.lock).openSync(mode: FileMode.append);
            try {
              lock.lockSync(FileLock.exclusive);
            } on FileSystemException {
              throw OpeningIssue.inUse;
            }
          }
          if (!File(paths.registry).existsSync())
            _ProfileRegistry.initialize(paths);
          registry = _ProfileRegistry.open(paths, readOnly: readOnly);
          return await work(registry, paths);
        } finally {
          try {
            registry?.db.close();
          } finally {
            try {
              lock?.closeSync();
            } finally {
              _roots.remove(key);
            }
          }
        }
      } on OpeningIssue catch (issue) {
        return issue.error<T>();
      } on SqliteException catch (error) {
        return OpeningIssue.fromSql(error).error<T>();
      } on FileSystemException {
        return OpeningIssue.filesystem.error<T>();
      } on FormatException {
        return OpeningIssue.invalidLibrary.error<T>();
      } on StateError {
        return OpeningIssue.uncertain.error<T>();
      } on Exception {
        return OpeningIssue.uncertain.error<T>();
      }
    });
  }

  Future<Result<ProfileCatalog>> listProfiles() =>
      _withRegistry<ProfileCatalog>((registry, _) async {
        final ready = <ProfileOption>[];
        final pending = <OperationId>[];
        ProfilePair? selected;
        if (registry != null) {
          final preference = registry.selected;
          for (final e in registry.entries) {
            if (!_allowed(e.pair)) continue;
            if (!e.ready) {
              pending.add(e.operation);
              continue;
            }
            if (e.pair == preference) selected = e.pair;
            ready.add((
              name: e.name,
              pair: e.pair,
              label: '${e.name} · ${e.pair.library.value}',
            ));
          }
        }
        return Ok((
          profiles: List<ProfileOption>.unmodifiable(ready),
          pending: List<OperationId>.unmodifiable(pending),
          selected: selected,
        ));
      }, readOnly: true);

  /// A replay returns the original receipt without selecting the pair again.
  Future<Result<ProfileReceipt>> createProfile(
    OperationId op,
    String displayName, {
    InstalledSource? source,
  }) {
    final name = displayName.trim();
    if (name.isEmpty || !_validSource(source))
      return Future.value(Err(ErrorCode.invalidInput, 'Invalid enrollment'));
    return _enroll(op, name, source);
  }

  Future<Result<ProfileReceipt>> resumeEnrollment(OperationId op) =>
      _enroll(op, null, null);

  Future<Result<ProfileReceipt>> _enroll(
    OperationId op,
    String? name,
    InstalledSource? source,
  ) => _withRegistry<ProfileReceipt>((registry, paths) async {
    if (registry == null) return _denied();
    var intent = registry.find(op);
    if (intent != null) {
      if (!_allowed(intent.pair)) return _denied();
      if (name != null && (intent.name != name || intent.source != source))
        return Err(ErrorCode.idempotencyConflict, 'Enrollment already used');
      if (intent.ready) return Ok(intent.receipt);
    } else if (name == null) {
      return _denied();
    }
    if (_session != null) return _active();
    if (intent == null) {
      final pair = (
        profile: EntityId<Profile>(_next()),
        library: LibraryId(_next()),
      );
      if (!_allowed(pair)) return _denied();
      final stage = _next();
      if (paths.stage(stage).existsSync() ||
          paths.destination(pair).existsSync())
        throw OpeningIssue.uncertain;
      intent = registry.reserve(op, name!, source, pair, stage, _next);
      checkpoint(OpeningPoint.profileReserved);
    }
    if (!_allowed(intent.pair)) return _denied();
    final prepared = await _prepare(registry, paths, intent);
    if (prepared is Err<_Enrollment>) return _copyError(prepared);
    final opened = await _activate(
      registry,
      paths,
      (prepared as Ok<_Enrollment>).value,
    );
    if (opened is Err<ProfileSession>) return _copyError(opened);
    return Ok(intent.receipt);
  }, create: name != null);

  Err<T> _copyError<T>(Err<Object?> err) =>
      Err(err.code, err.message, details: err.details);

  Future<Result<LibraryStore>> _open(
    _Enrollment e,
    Directory directory, {
    bool create = false,
    bool activate = false,
  }) => LibraryStore._open(
    directory: directory,
    profile: e.pair.profile,
    library: e.pair.library,
    learner: e.learner,
    actor: e.actor,
    clock: clock,
    create: create,
    provisional: true,
    dispatch: activate ? (dispatchFor?.call(e.pair) ?? dispatch) : null,
  );

  // Only an uninitialized database in our reserved staging area can be
  // abandoned. The original directory stays intact for recovery.
  bool _partial(File file) {
    final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
    try {
      return db.userVersion == 0 &&
          db.select('SELECT 1 FROM sqlite_schema LIMIT 1').isEmpty;
    } finally {
      db.close();
    }
  }

  Future<Result<_Enrollment>> _prepare(
    _ProfileRegistry registry,
    _LibraryPaths paths,
    _Enrollment e,
  ) async {
    var stage = paths.stage(e.stage);
    final finalDir = paths.destination(e.pair);
    final recoveringPrepared = e.phase == 'prepared';
    if (e.phase == 'reserved') {
      if (finalDir.existsSync()) throw OpeningIssue.uncertain;
      paths.checkLibrary(stage);
      final file = File(p.join(stage.path, 'library.db'));
      if (file.existsSync() && _partial(file)) {
        final next = _next();
        if (paths.stage(next).existsSync()) throw OpeningIssue.uncertain;
        e = registry.replaceStage(e, next);
      }
      stage = paths.stage(e.stage, create: true);
      paths.checkLibrary(stage);
      final create = !File(p.join(stage.path, 'library.db')).existsSync();
      if (create &&
          stage
              .listSync(followLinks: false)
              .any((entry) => p.basename(entry.path) != 'library.db.lock'))
        throw OpeningIssue.uncertain;
      final first = await _open(e, stage, create: create);
      if (first is Err<LibraryStore>) return _copyError(first);
      await (first as Ok<LibraryStore>).value.close();
      if (!_allowed(e.pair)) return _denied();
      await _install(paths, stage, e);
      if (!_allowed(e.pair)) return _denied();
      paths.checkLibrary(stage);
      final verified = await _open(e, stage);
      if (verified is Err<LibraryStore>) return _copyError(verified);
      await (verified as Ok<LibraryStore>).value.close();
      _verifyContent(stage, e);
      e = registry.prepared(e);
      checkpoint(OpeningPoint.profilePrepared);
    }
    if (stage.existsSync() == finalDir.existsSync())
      throw OpeningIssue.uncertain;
    if (stage.existsSync()) {
      paths.checkLibrary(stage);
      _verifyContent(stage, e);
      if (!_allowed(e.pair)) return _denied();
      if (recoveringPrepared) {
        final check = await _open(e, stage);
        if (check is Err<LibraryStore>) return _copyError(check);
        await (check as Ok<LibraryStore>).value.close();
        if (!_allowed(e.pair)) return _denied();
      }
      paths.promote(e);
      checkpoint(OpeningPoint.profilePromoted);
    }
    return Ok(e);
  }

  Future<void> _install(
    _LibraryPaths paths,
    Directory stage,
    _Enrollment e,
  ) async {
    final source = e.source;
    final installed = File(p.join(stage.path, 'initial.data'));
    if (source == null || installed.existsSync()) {
      _verifyContent(stage, e);
      return;
    }
    final load = loadSource;
    if (load == null) throw OpeningIssue.missing;
    final bytes = List<int>.of(await load(source), growable: false);
    if (bytes.isEmpty || sha256.convert(bytes).toString() != source.digest)
      throw OpeningIssue.invalidLibrary;
    // The caller checks authorization again before marking the stage prepared.
    if (!_allowed(e.pair)) return;
    final current = paths.stage(e.stage);
    paths.checkLibrary(current);
    final temp = File(p.join(current.path, 'initial-${_next()}.tmp'));
    temp.createSync(exclusive: true);
    temp.writeAsBytesSync(bytes, flush: true);
    if (installed.existsSync()) throw OpeningIssue.uncertain;
    temp.renameSync(installed.path);
    checkpoint(OpeningPoint.profileInstalled);
  }

  bool _verifyContent(Directory dir, _Enrollment e) {
    final file = File(p.join(dir.path, 'initial.data'));
    _safeFile(file.path);
    final source = e.source;
    if (source == null) {
      if (file.existsSync()) throw OpeningIssue.uncertain;
      return false;
    }
    if (!file.existsSync()) throw OpeningIssue.missing;
    if (sha256.convert(file.readAsBytesSync()).toString() != source.digest)
      throw OpeningIssue.invalidLibrary;
    return true;
  }

  Future<Result<ProfileSession>> selectLibrary(ProfilePair pair) =>
      _withRegistry<ProfileSession>((registry, paths) async {
        if (registry == null) return _denied();
        return _select(registry, paths, pair);
      });

  Future<Result<ProfileSession?>> reopenLast() =>
      _withRegistry<ProfileSession?>((registry, paths) async {
        if (_session != null) return _active();
        final pair = registry?.selected;
        if (registry == null || pair == null) return Ok<ProfileSession?>(null);
        return _select(registry, paths, pair);
      });

  Future<Result<ProfileSession>> _select(
    _ProfileRegistry registry,
    _LibraryPaths paths,
    ProfilePair pair,
  ) async {
    if (!_allowed(pair)) return _denied();
    if (_session != null) return _active();
    final e = registry.entries
        .where((e) => e.ready && e.pair == pair)
        .firstOrNull;
    if (e == null) return _denied();
    return _activate(registry, paths, e);
  }

  Future<Result<ProfileSession>> _activate(
    _ProfileRegistry registry,
    _LibraryPaths paths,
    _Enrollment e,
  ) async {
    if (!_allowed(e.pair)) return _denied();
    _opening = e.pair;
    try {
      return await _openDestination(registry, paths, e);
    } finally {
      _opening = null;
    }
  }

  Future<Result<ProfileSession>> _openDestination(
    _ProfileRegistry registry,
    _LibraryPaths paths,
    _Enrollment e,
  ) async {
    final dir = paths.destination(e.pair);
    paths.checkLibrary(dir);
    final result = await _open(e, dir, activate: true);
    if (result is Err<LibraryStore>) return _copyError(result);
    final store = (result as Ok<LibraryStore>).value;
    var activated = false;
    var revoked = false;
    store._permit = () {
      if (!revoked && !_allowed(e.pair)) revoked = true;
      return !revoked;
    };
    try {
      if (!_allowed(e.pair)) return _denied();
      if (_turn != _epoch) return _expired();
      final installed = _verifyContent(dir, e);
      final resolve = resolveEntry;
      // Until the host supplies the query for goals and imported material, the
      // only available content is the verified local installation.
      final entry = resolve == null
          ? (installed ? ProfileEntry.chooseGoal : ProfileEntry.addContent)
          : await resolve(store, e.source);
      if (!store._authorized()) return _denied();
      if (_turn != _epoch || store._closing != null) return _expired();
      registry.activate(e);
      checkpoint(OpeningPoint.profileActivated);
      final session = ProfileSession._(e.pair, store, entry, blockAccess);
      store._onClosing = (closing) {
        _draining = store;
        _retiring = closing;
        void released() {
          _draining = null;
          _retiring = null;
        }

        unawaited(
          closing.then<void>(
            (_) => released(),
            onError: (Object _) => released(),
          ),
        );
        if (identical(_session, session)) _session = null;
        session._retired.complete();
      };
      store._provisional = false;
      _session = session;
      activated = true;
      store._dispatch.notify();
      return Ok(session);
    } finally {
      if (!activated) await store.close();
    }
  }
}
