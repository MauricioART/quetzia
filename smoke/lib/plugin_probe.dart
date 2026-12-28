import 'dart:io';

import 'package:drift/drift.dart' show GeneratedDatabase, TableInfo;
import 'package:drift/native.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class ProbeDatabase extends GeneratedDatabase {
  ProbeDatabase(File file) : super(NativeDatabase(file));

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo> get allTables => const [];
}

void require(bool success, String check) {
  if (!success) throw StateError(check);
}

Future<String> checkDirectory() async {
  final root = await getApplicationSupportDirectory();
  final folder = await root.createTemp('nexo_001_a_');
  final sample = File('${folder.path}/sample.txt');
  try {
    await sample.writeAsString('sample', flush: true);
    require(await sample.readAsString() == 'sample', 'read');
  } finally {
    if (await sample.exists()) await sample.delete();
    await folder.delete();
  }
  return 'write, read, cleanup';
}

Future<String> checkDatabase(Directory folder) async {
  final file = File('${folder.path}/probe.db');
  final first = ProbeDatabase(file);
  try {
    await first.customStatement(
      'CREATE TABLE sample (id INTEGER PRIMARY KEY, value TEXT)',
    );
    await first.customStatement('INSERT INTO sample VALUES (?, ?)', [
      1,
      'synthetic',
    ]);
  } finally {
    await first.close();
  }
  require(await file.length() > 0, 'file');
  final second = ProbeDatabase(file);
  try {
    final row = await second
        .customSelect(
          'SELECT sqlite_version() AS version, value FROM sample WHERE id = 1',
        )
        .getSingle();
    require(row.read<String>('value') == 'synthetic', 'reopen');
    return 'SQLite ${row.read<String>('version')} persisted after reopen';
  } finally {
    await second.close();
  }
}

Future<String> checkStorage() async {
  // This CI fixture stores synthetic data locally and has no shared keychain.
  const store = FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  final key = 'quetzia_probe_${DateTime.now().microsecondsSinceEpoch}';
  stdout.writeln('KEYCHAIN_STEP contains');
  require(!await store.containsKey(key: key), 'key collision');
  stdout.writeln('KEYCHAIN_STEP write');
  await store.write(key: key, value: 'synthetic-test');
  try {
    stdout.writeln('KEYCHAIN_STEP read');
    require(await store.read(key: key) == 'synthetic-test', 'read');
  } finally {
    stdout.writeln('KEYCHAIN_STEP delete');
    await store.delete(key: key);
  }
  stdout.writeln('KEYCHAIN_STEP read_after_delete');
  require(await store.read(key: key) == null, 'delete');
  return Platform.isMacOS
      ? 'local macOS keychain: create, read, delete, read null'
      : 'create, read, delete, read null';
}

Future<String> checkUrl() async {
  const safariProbe = String.fromEnvironment('T007_SAFARI_PROBE');
  final testUrl = Uri.https(
    'example.com',
    '/',
    safariProbe.isEmpty ? null : {'quetzia_t007': safariProbe},
  );
  final supported = await canLaunchUrl(testUrl);
  require(
    await launchUrl(testUrl, mode: LaunchMode.externalApplication),
    'launch',
  );
  return 'canLaunchUrl=$supported launchUrl=true url=$testUrl';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final folder = await Directory.systemTemp.createTemp('quetzia_t007_');
  final results = File('${folder.path}/results.log');
  final status = ValueNotifier<String>('QUETZIA-001-A');
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: ValueListenableBuilder(
            valueListenable: status,
            builder: (_, message, _) => Text(message),
          ),
        ),
      ),
    ),
  );
  await WidgetsBinding.instance.endOfFrame;
  Future<void> check(String name, Future<String> Function() action) async {
    status.value = name;
    stdout.writeln('BEGIN $name');
    String result;
    try {
      result = 'PASS $name ${await action()}';
    } catch (error) {
      result = 'FAIL $name ${error.runtimeType}';
      if (error is StateError) result += ' ${error.message}';
      if (error is PlatformException) {
        result += ' code=${error.code} message=${error.message}';
      }
    }
    await results.writeAsString(
      '$result\n',
      mode: FileMode.append,
      flush: true,
    );
    stdout.writeln(result);
    status.value = result;
  }

  await check('path_provider', checkDirectory);
  await check('drift+sqlite3', () => checkDatabase(folder));
  await check('flutter_secure_storage', checkStorage);
  if (Platform.isMacOS) await check('url_launcher', checkUrl);
  stdout.writeln('FIXTURE_DIR ${folder.path}');
  const name = 'quetzia-t007.txt';
  const types = [
    XTypeGroup(
      label: 'Texto',
      extensions: ['txt'],
      uniformTypeIdentifiers: ['public.plain-text'],
    ),
  ];
  final sample = File.fromUri(folder.uri.resolve(name));
  await check('file_selector.save', () async {
    final choice = await getSaveLocation(
      initialDirectory: folder.path,
      suggestedName: Platform.isMacOS ? 'quetzia-t007' : name,
      acceptedTypeGroups: types,
      confirmButtonText: Platform.isMacOS ? 'T007 Save' : null,
    );
    if (choice == null) throw StateError('save cancelled');
    final chosenFile = File(choice.path);
    final sameParent = await FileSystemEntity.identical(
      chosenFile.parent.path,
      folder.path,
    );
    require(
      chosenFile.uri.pathSegments.last == name && sameParent,
      'unexpected save location: ${chosenFile.uri.pathSegments.last}, '
      'parent matches=$sameParent',
    );
    await chosenFile.create(exclusive: true);
    await chosenFile.writeAsString('quetzia-sample', flush: true);
    stdout.writeln('SAMPLE_PATH ${chosenFile.path}');
    return 'saved';
  });
  await check('file_selector.open', () async {
    final choice = await openFile(
      initialDirectory: folder.path,
      acceptedTypeGroups: types,
      confirmButtonText: Platform.isMacOS ? 'T007 Open' : null,
    );
    if (choice == null) throw StateError('open cancelled');
    require(
      await FileSystemEntity.identical(choice.path, sample.path),
      'unexpected selection',
    );
    require(await choice.readAsString() == 'quetzia-sample', 'content');
    return 'contents match';
  });
  await check('file_selector.cancel', () async {
    final choice = await openFile(
      initialDirectory: folder.path,
      acceptedTypeGroups: types,
      confirmButtonText: Platform.isMacOS ? 'T007 Cancel Probe' : null,
    );
    require(choice == null, 'expected cancellation');
    return 'null';
  });
  if (!Platform.isMacOS) await check('url_launcher', checkUrl);
  status.value = await results.readAsString();
}
