part of '../quetzia_storage.dart';

/// Resolve the product directory relative to the current desktop account.
/// A sandboxed host can supply its container's support directory directly.
Directory desktopProfileRoot({
  Map<String, String>? environment,
  String? system,
  Directory? applicationSupport,
}) {
  final env = environment ?? Platform.environment;
  String absolute(String? value) {
    if (value == null || !p.isAbsolute(value)) throw OpeningIssue.directory;
    return value;
  }

  switch (system ?? Platform.operatingSystem) {
    case 'windows':
      return Directory(p.join(absolute(env['LOCALAPPDATA']), 'Nexo'));
    case 'macos':
      final support =
          applicationSupport?.path ??
          p.join(absolute(env['HOME']), 'Library', 'Application Support');
      return Directory(p.join(absolute(support), 'Nexo'));
    case 'linux':
      final xdg = env['XDG_DATA_HOME'];
      final data = xdg != null && p.isAbsolute(xdg)
          ? xdg
          : p.join(absolute(env['HOME']), '.local', 'share');
      return Directory(p.join(data, 'nexo'));
    default:
      throw OpeningIssue.directory;
  }
}

void _checkType(String path, FileSystemEntityType expected) {
  final type = FileSystemEntity.typeSync(path, followLinks: false);
  if (type != expected && type != FileSystemEntityType.notFound)
    throw OpeningIssue.directory;
}

void _safeFile(String path) => _checkType(path, FileSystemEntityType.file);

final class _LibraryPaths {
  _LibraryPaths(this.root);
  final Directory root;
  String get registry => p.join(root.path, 'registry.db');
  String get lock => p.join(root.path, 'registry.lock');
  bool get hasMaterial => ['profiles', 'staging'].any(
    (name) =>
        FileSystemEntity.typeSync(
          p.join(root.path, name),
          followLinks: false,
        ) !=
        FileSystemEntityType.notFound,
  );

  Directory _directory(List<String> segments, {bool create = false}) {
    var current = root;
    for (final segment in segments) {
      final next = Directory(p.join(current.path, segment));
      _checkType(next.path, FileSystemEntityType.directory);
      if (create && !next.existsSync()) next.createSync();
      if (next.existsSync() &&
          !p.equals(next.resolveSymbolicLinksSync(), next.path))
        throw OpeningIssue.directory;
      current = next;
    }
    return current;
  }

  Directory stage(String id, {bool create = false}) =>
      _directory(['staging', id], create: create);
  Directory destination(ProfilePair pair) => _directory([
    'profiles',
    pair.profile.value,
    'libraries',
    pair.library.value,
  ]);

  void promote(_Enrollment intent) {
    final source = stage(intent.stage);
    _directory([
      'profiles',
      intent.pair.profile.value,
      'libraries',
    ], create: true);
    final target = destination(intent.pair);
    if (target.existsSync() || !source.existsSync())
      throw OpeningIssue.uncertain;
    // Both locations are under the same account lock on one local filesystem.
    source.renameSync(target.path);
  }

  void checkLibrary(Directory dir) {
    _checkDatabase(p.join(dir.path, 'library.db'));
    _safeFile(p.join(dir.path, 'initial.data'));
    if (FileSystemEntity.typeSync(
          p.join(dir.path, 'nexo.db'),
          followLinks: false,
        ) !=
        FileSystemEntityType.notFound)
      throw OpeningIssue.uncertain;
  }
}

void _checkDatabase(String path) {
  for (final suffix in ['', '.lock', '-shm', '-wal', '-journal']) {
    final file = '$path$suffix';
    _safeFile(file);
    if (suffix.startsWith('-') &&
        File(file).existsSync() &&
        !File(path).existsSync())
      throw OpeningIssue.uncertain;
  }
}
