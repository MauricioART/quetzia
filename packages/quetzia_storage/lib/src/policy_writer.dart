import 'dart:convert';

import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:sqlite3/sqlite3.dart';

import 'migrations.dart';
import 'policy_metadata.dart';

// Caller owns the transaction and validates scope before invoking this helper.
List<PolicyResolution> adaptPolicies(
  Database writer,
  List<PolicyMetadata> records,
  DateTime Function() now, {
  required PolicyRegistry registry,
}) {
  final results = <PolicyResolution>[];
  for (final record in records) {
    final existing = _lookup(writer, record);
    if (existing.isNotEmpty) {
      final row = existing.single;
      final source = _source(row);
      if (jsonEncode(source) != jsonEncode(record.sourceValues))
        throw const PolicyConflict();
      results.add(policyFromRow(row));
      continue;
    }
    final resolution = registry.resolve(record);
    writer.execute('INSERT INTO me_policy_revision VALUES(?,?,?,?,?,?,?,?)', [
      ...record.sourceValues,
      utcStamp(now()),
    ]);
    writer.execute('INSERT INTO me_selector_resolution VALUES(?,?,?,?,2)', [
      record.revisionId.value,
      resolution.selectorVersion,
      resolution.source,
      resolution.registryEntryId,
    ]);
    final row = _lookup(writer, record).single;
    results.add(policyFromRow(row));
  }
  return List.unmodifiable(results);
}

PolicyResolution policyFromRow(Map<String, Object?> row) {
  final metadata = PolicyMetadata(
    policyId: EntityId<Policy>(row['policy_id'] as String),
    revisionId: RevisionId(row['revision_id'] as String),
    kind: row['policy_kind'] as String,
    selectorVersion: row['source_selector_version'] as String?,
    payload:
        (jsonDecode(row['payload_json'] as String) as Map<String, dynamic>),
    payloadSchemaVersion: row['payload_schema_version'] as int,
    sourceRef: row['source_ref'] as String,
  ).normalized();
  return PolicyResolution(
    metadata: metadata,
    selectorVersion: row['selector_version'] as String?,
    source: row['resolution_source'] as String,
    registryEntryId: row['registry_entry_id'] as String?,
    recordedAt: DateTime.parse(row['recorded_at'] as String),
  );
}

List<Row> _lookup(Database writer, PolicyMetadata record) => writer.select(
  '''
 SELECT p.*,r.selector_version,r.resolution_source,r.registry_entry_id
 FROM me_policy_revision p JOIN me_selector_resolution r ON r.policy_revision_id=p.revision_id
 WHERE p.revision_id=?
 ''',
  [record.revisionId.value],
);
List<Object?> _source(Row row) => [
  'revision_id',
  'policy_id',
  'policy_kind',
  'source_selector_version',
  'payload_json',
  'payload_schema_version',
  'source_ref',
].map((key) => row[key]).toList();

List<PolicyResolution> replayPolicies(
  Database writer,
  List<PolicyMetadata> records,
  Object? ids,
) {
  if (ids is! List || ids.length != records.length)
    throw const FormatException('Invalid batch');
  final values = <PolicyResolution>[];
  for (var i = 0; i < records.length; i++) {
    final record = records[i];
    if (ids[i] != record.revisionId.value)
      throw const FormatException('Invalid order');
    final rows = _lookup(writer, record);
    if (rows.length != 1 ||
        jsonEncode(_source(rows.single)) != jsonEncode(record.sourceValues)) {
      throw const FormatException('Missing or inconsistent policy');
    }
    values.add(policyFromRow(rows.single));
  }
  return List.unmodifiable(values);
}
