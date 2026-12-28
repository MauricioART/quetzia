const currentSchemaVersion = 3;
const storageAppVersion = '0.3.0';

const commandSchema = '''
CREATE TABLE command_result (
 library_id TEXT NOT NULL CHECK(length(library_id)=36),
 actor_id TEXT NOT NULL CHECK(length(actor_id)>0),
 operation_id TEXT NOT NULL CHECK(length(operation_id)>0),
 command_type TEXT NOT NULL CHECK(length(trim(command_type))>0),
 command_version INTEGER NOT NULL CHECK(command_version>0),
 payload_hash BLOB NOT NULL CHECK(length(payload_hash)=32),
 result_version INTEGER NOT NULL CHECK(result_version>0),
 result_json TEXT NOT NULL CHECK(json_valid(result_json) AND json_type(result_json)='object'),
 committed_at TEXT NOT NULL CHECK(length(committed_at)=27 AND substr(committed_at,-1)='Z'),
 PRIMARY KEY(library_id,actor_id,operation_id)
) STRICT;
CREATE TABLE outbox (
 seq INTEGER PRIMARY KEY AUTOINCREMENT CHECK(seq>0),
 event_id TEXT NOT NULL UNIQUE CHECK(length(event_id)=36),
 library_id TEXT NOT NULL,
 actor_id TEXT NOT NULL,
 operation_id TEXT NOT NULL,
 event_type TEXT NOT NULL CHECK(length(trim(event_type))>0),
 schema_version INTEGER NOT NULL CHECK(schema_version>0),
 entity_id TEXT NOT NULL CHECK(length(trim(entity_id))>0),
 revision_id TEXT NOT NULL CHECK(length(revision_id)=36),
 recorded_at TEXT NOT NULL CHECK(length(recorded_at)=27 AND substr(recorded_at,-1)='Z'),
 refs_json TEXT NOT NULL CHECK(json_valid(refs_json) AND json_type(refs_json)='object'),
 FOREIGN KEY(library_id,actor_id,operation_id) REFERENCES command_result(library_id,actor_id,operation_id) ON DELETE RESTRICT
) STRICT;
CREATE INDEX events_by_command ON outbox(library_id,actor_id,operation_id,seq);
''';
