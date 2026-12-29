const currentSchemaVersion = 4;
const storageAppVersion = '0.4.0';

const deliverySchema = '''
CREATE TABLE consumer_delivery (
 consumer TEXT NOT NULL CHECK(length(trim(consumer))>0),
 event_id TEXT NOT NULL REFERENCES outbox(event_id) ON DELETE RESTRICT,
 state TEXT NOT NULL CHECK(state IN ('waiting','pending','done')),
 attempts INTEGER NOT NULL CHECK(attempts>0),
 pending_revision_id TEXT CHECK(
   length(pending_revision_id)=36 AND
   pending_revision_id GLOB '????????-????-????-????-????????????' AND
   length(replace(pending_revision_id,'-',''))=32 AND
   replace(pending_revision_id,'-','') NOT GLOB '*[^0-9a-f]*'),
 last_error TEXT,
 PRIMARY KEY(consumer,event_id),
 CHECK(
   (state='done' AND pending_revision_id IS NULL AND last_error IS NULL) OR
   (state='waiting' AND pending_revision_id IS NOT NULL AND last_error IS 'predecessor_missing') OR
   (state='pending' AND pending_revision_id IS NULL AND last_error IS NOT NULL AND
     last_error IN ('unsupported_version','invalid_reference','permission_denied','retryable','operation_conflict')))
) STRICT;
CREATE INDEX deliveries_by_state ON consumer_delivery(consumer,state,event_id);
CREATE INDEX events_by_revision ON outbox(library_id,entity_id,revision_id,event_type);
''';
