const currentSchemaVersion = 2;
const storageAppVersion = '0.2.0';

const policySchema = '''
CREATE TABLE me_policy_revision (
 revision_id TEXT PRIMARY KEY CHECK(length(revision_id)=36),
 policy_id TEXT NOT NULL CHECK(length(policy_id)=36),
 policy_kind TEXT NOT NULL CHECK(length(trim(policy_kind))>0),
 source_selector_version TEXT CHECK(source_selector_version IS NULL OR length(trim(source_selector_version))>0),
 payload_json TEXT NOT NULL CHECK(json_valid(payload_json) AND json_type(payload_json)='object'),
 payload_schema_version INTEGER NOT NULL CHECK(payload_schema_version>0),
 source_ref TEXT NOT NULL CHECK(length(trim(source_ref))>0),
 recorded_at TEXT NOT NULL
) STRICT;
CREATE INDEX policy_by_identity ON me_policy_revision(policy_id,recorded_at,revision_id);
CREATE TABLE me_selector_resolution (
 policy_revision_id TEXT PRIMARY KEY REFERENCES me_policy_revision(revision_id) ON DELETE RESTRICT,
 selector_version TEXT CHECK(selector_version IS NULL OR length(trim(selector_version))>0),
 resolution_source TEXT NOT NULL CHECK(resolution_source IN ('declared','migration_registry','missing')),
 registry_entry_id TEXT,
 schema_migration_version INTEGER NOT NULL REFERENCES schema_migration(version) ON DELETE RESTRICT,
 CHECK(
 (resolution_source='declared' AND selector_version IS NOT NULL AND registry_entry_id IS NULL) OR
 (resolution_source='migration_registry' AND selector_version IS NOT NULL AND registry_entry_id IS NOT NULL AND length(trim(registry_entry_id))>0) OR
 (resolution_source='missing' AND selector_version IS NULL AND registry_entry_id IS NULL))
) STRICT;
CREATE INDEX pending_selector ON me_selector_resolution(policy_revision_id) WHERE selector_version IS NULL;
''';
