import 'dart:convert';

import 'package:drift/drift.dart' show QueryExecutor;
import 'package:quetzia_contracts/quetzia_contracts.dart';
import 'package:sqlite3/sqlite3.dart';

abstract final class LocalEvent {}

/// Only typed references cross the owner boundary. No command body or DTO.
final class PendingEvent {
  const PendingEvent({
    required this.id,
    required this.type,
    required this.version,
    required this.entity,
    required this.revision,
    this.predecessor,
  });
  final EntityId<LocalEvent> id;
  final String type;
  final int version;
  final EntityId<Object> entity;
  final RevisionId revision;
  final RevisionId? predecessor;
}

void appendEvents(
  Database db,
  CommandMeta meta,
  String stamp,
  List<PendingEvent> events,
) {
  for (final event in events) {
    db.execute(
      '''INSERT INTO outbox(event_id,library_id,actor_id,operation_id,event_type,schema_version,entity_id,revision_id,recorded_at,refs_json)
 VALUES(?,?,?,?,?,?,?,?,?,?)''',
      [
        event.id.value,
        meta.libraryId.value,
        meta.actorId.value,
        meta.operationId.value,
        event.type,
        event.version,
        event.entity.value,
        event.revision.value,
        stamp,
        jsonEncode({
          if (event.predecessor != null)
            'predecessor': event.predecessor!.value,
        }),
      ],
    );
  }
}

typedef LocalEnvelope = ({
  int seq,
  EntityId<LocalEvent> id,
  LibraryId library,
  String type,
  int version,
  EntityId<Object> entity,
  RevisionId revision,
  DateTime recordedAt,
  RevisionId? predecessor,
});
typedef OutboxPage = ({List<LocalEnvelope> items, int position, bool more});

// One file per library. Seek by rowid (seq) instead of sorting every
// operation from events_by_command into a temporary B-tree.
const outboxPageSql = '''
 SELECT seq,event_id,event_type,schema_version,entity_id,revision_id,recorded_at,refs_json
 FROM outbox NOT INDEXED WHERE library_id=? AND seq>? ORDER BY seq LIMIT ?
 ''';

/// Internal to the authorized library reader. Position is not a delivery mark.
Future<Result<OutboxPage>> readOutbox(
  QueryExecutor reader,
  LibraryId library, {
  required int afterSeq,
  required int limit,
}) async {
  if (afterSeq < 0 || limit < 1 || limit > 100)
    return Err(ErrorCode.invalidInput, 'Invalid event page');
  try {
    final rows = await reader.runSelect(outboxPageSql, [
      library.value,
      afterSeq,
      limit + 1,
    ]);
    final items = <LocalEnvelope>[];
    for (final row in rows.take(limit)) {
      // The generic reader only knows the original reference format.
      items.add(
        row['schema_version'] == 1
            ? decodeEnvelope(row, library)
            : _envelope(row, library, null),
      );
    }
    return Ok((
      items: List<LocalEnvelope>.unmodifiable(items),
      position: items.isEmpty ? afterSeq : items.last.seq,
      more: rows.length > limit,
    ));
  } on SqliteException {
    return Err(ErrorCode.storageError, 'Unable to read events');
  } on FormatException {
    return Err(ErrorCode.storageError, 'Invalid event');
  }
}

typedef DecodePredecessor = RevisionId? Function(
  int version,
  Map<String, Object?> refs,
);

RevisionId? _standard(int version, Map<String, Object?> refs) {
  final value = refs['predecessor'];
  if (value == null) return null;
  if (value is! String) throw const FormatException();
  return RevisionId(value);
}

LocalEnvelope decodeEnvelope(
  Map<String, Object?> row,
  LibraryId library, {
  DecodePredecessor? decode,
}) {
  final refs = jsonDecode(row['refs_json'] as String) as Map<String, dynamic>;
  final predecessor = (decode ?? _standard)(row['schema_version'] as int, refs);
  return _envelope(row, library, predecessor);
}

LocalEnvelope _envelope(
  Map<String, Object?> row,
  LibraryId library,
  RevisionId? predecessor,
) {
  return (
    seq: row['seq'] as int,
    id: EntityId<LocalEvent>(row['event_id'] as String),
    library: library,
    type: row['event_type'] as String,
    version: row['schema_version'] as int,
    entity: EntityId<Object>(row['entity_id'] as String),
    revision: RevisionId(row['revision_id'] as String),
    recordedAt: DateTime.parse(row['recorded_at'] as String),
    predecessor: predecessor,
  );
}
