import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart'
    show QueryExecutorUser, QueryExecutor, OpeningDetails;
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import 'recovery.dart';
import 'schema_v1.dart' as v1;
import 'schema_v2.dart' show policySchema;
import 'schema_v3.dart' show commandSchema;
import 'schema_v4.dart' show deliverySchema;
import 'schema_v5.dart';

String scriptChecksum(String text) =>
    sha256.convert(utf8.encode(text)).toString();
String utcStamp(DateTime time) {
  final text = time.toUtc().toIso8601String();
  return text.length == 24 ? '${text.substring(0, 23)}000Z' : text;
}

List<List<Object?>> _catalog(Database db) => db
    .select(
      "SELECT type,name,tbl_name,sql FROM sqlite_schema WHERE name NOT LIKE 'sqlite_%' ORDER BY name",
    )
    .map((r) => r.values.toList())
    .toList();

final class ScopeMismatch implements Exception {}

int inspectLibrary(Database db, String profile, String library) {
  final version = db.userVersion;
  if (version > currentSchemaVersion) throw OpeningIssue.futureSchema;
  if (version < 1) throw OpeningIssue.unknownSchema;
  try {
    validateSchema(db);
    final scope = db
        .select('SELECT profile_id,library_id FROM library_scope WHERE slot=1')
        .single;
    if (scope['profile_id'] != profile || scope['library_id'] != library)
      throw ScopeMismatch();
  } on StateError {
    throw OpeningIssue.invalidLibrary;
  }
  return version;
}

/// Check actual constraints and indexes as well as the recorded script hashes.
void validateSchema(Database db) {
  final version = db.userVersion;
  if (version < 1 || version > currentSchemaVersion) throw StateError('schema');
  final expected = sqlite3.openInMemory();
  try {
    expected.execute(v1.schema);
    if (version >= 2) expected.execute(policySchema);
    if (version >= 3) expected.execute(commandSchema);
    if (version >= 4) expected.execute(deliverySchema);
    if (version >= 5) expected.execute(navigationSchema);
    if (jsonEncode(_catalog(db)) != jsonEncode(_catalog(expected)))
      throw StateError('catalog');
  } finally {
    expected.close();
  }
  final entries = db.select(
    'SELECT version,checksum FROM schema_migration ORDER BY version',
  );
  final checksums = [
    scriptChecksum(v1.schema),
    scriptChecksum(policySchema),
    scriptChecksum(commandSchema),
    scriptChecksum(deliverySchema),
    scriptChecksum(navigationSchema),
  ];
  if (entries.length != version) throw StateError('history');
  for (var i = 0; i < version; i++) {
    if (entries[i]['version'] != i + 1 ||
        entries[i]['checksum'] != checksums[i])
      throw StateError('checksum');
  }
  validateIntegrity(db);
}

void validateIntegrity(Database db) {
  if (db.select('PRAGMA integrity_check').any((r) => r.values.single != 'ok') ||
      db.select('PRAGMA foreign_key_check').isNotEmpty)
    throw StateError('integrity');
}

/// Runs inside the caller's transaction for both fresh files and v1 upgrades.
void applyPolicySchema(Database db, DateTime now) {
  db.execute(policySchema);
  checkpoint(OpeningPoint.schemaApplied);
  db.execute('INSERT INTO schema_migration VALUES(2,?,?,?)', [
    scriptChecksum(policySchema),
    utcStamp(now),
    storageAppVersion,
  ]);
  db.userVersion = 2;
  validateSchema(db);
}

/// All pending steps share the caller's transaction and verified backup.
void applyPendingSchemas(Database db, DateTime now) {
  if (db.userVersion == 1) applyPolicySchema(db, now);
  if (db.userVersion == 2) {
    db.execute(commandSchema);
    checkpoint(OpeningPoint.commandsApplied);
    db.execute('INSERT INTO schema_migration VALUES(3,?,?,?)', [
      scriptChecksum(commandSchema),
      utcStamp(now),
      storageAppVersion,
    ]);
    db.userVersion = 3;
    validateSchema(db);
  }
  if (db.userVersion == 3) {
    db.execute(deliverySchema);
    checkpoint(OpeningPoint.deliveriesApplied);
    db.execute('INSERT INTO schema_migration VALUES(4,?,?,?)', [
      scriptChecksum(deliverySchema),
      utcStamp(now),
      storageAppVersion,
    ]);
    db.userVersion = 4;
    validateSchema(db);
  }
  if (db.userVersion != 4) throw StateError('unexpected source');
  db.execute(navigationSchema);
  checkpoint(OpeningPoint.navigationApplied);
  db.execute('INSERT INTO schema_migration VALUES(5,?,?,?)', [
    scriptChecksum(navigationSchema),
    utcStamp(now),
    storageAppVersion,
  ]);
  db.userVersion = currentSchemaVersion;
  validateSchema(db);
}

final class _ExistingSchema implements QueryExecutorUser {
  _ExistingSchema(this.schemaVersion);
  @override
  final int schemaVersion;
  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

/// The application lock is held, and no transaction or reader is active.
/// Set backupReference before copying so callers retain a diagnostic on failure.
final class MigrationBackup {
  String? reference;
  bool verified = false;
  Future<void> create(Database writer, String path) async {
    final root = Directory(p.dirname(path));
    final staging = root.createTempSync('pre-v$currentSchemaVersion-');
    final target = p.join(staging.path, 'library.db');
    reference = p.relative(target, from: root.path);
    checkpoint(OpeningPoint.reserved);
    final executor = NativeDatabase.opened(
      writer,
      closeUnderlyingOnClose: false,
    );
    try {
      await executor.ensureOpen(_ExistingSchema(writer.userVersion));
      await executor.runCustom('VACUUM INTO ?', [target]);
    } finally {
      await executor.close();
    }
    checkpoint(OpeningPoint.copied);
    final copy = sqlite3.open(target, mode: OpenMode.readOnly);
    try {
      validateSchema(copy);
      if (copy.userVersion != writer.userVersion)
        throw StateError('backup_version');
      final original = writer.select('SELECT * FROM library_scope');
      if (jsonEncode(
            copy
                .select('SELECT * FROM library_scope')
                .map((r) => r.values.toList())
                .toList(),
          ) !=
          jsonEncode(original.map((r) => r.values.toList()).toList())) {
        throw StateError('backup_scope');
      }
    } finally {
      copy.close();
    }
    verified = true;
  }
}
