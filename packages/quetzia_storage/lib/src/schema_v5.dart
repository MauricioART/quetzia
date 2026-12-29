const currentSchemaVersion = 5;
const storageAppVersion = '0.5.0';

const navigationSchema = '''
CREATE TABLE navigation_state (
 slot INTEGER PRIMARY KEY CHECK(slot=1) REFERENCES library_scope(slot),
 block_id TEXT NOT NULL CHECK(length(block_id)=36),
 source_revision TEXT NOT NULL CHECK(length(source_revision)=36),
 revision_id TEXT NOT NULL CHECK(length(revision_id)=36)
) STRICT;
''';
