// The catalog and its fingerprint share one source of truth.
const schema = '''
CREATE TABLE library_scope (
  slot INTEGER PRIMARY KEY CHECK(slot = 1),
  profile_id TEXT NOT NULL CHECK(length(trim(profile_id)) > 0),
  library_id TEXT NOT NULL CHECK(length(trim(library_id)) > 0)
) STRICT;
CREATE TABLE schema_migration (
  version INTEGER PRIMARY KEY CHECK(version > 0),
  checksum TEXT NOT NULL CHECK(length(trim(checksum)) > 0),
  applied_at TEXT NOT NULL CHECK(length(trim(applied_at)) > 0),
  app_version TEXT NOT NULL CHECK(length(trim(app_version)) > 0)
) STRICT;
CREATE TABLE act_attempt (
  attempt_id TEXT PRIMARY KEY CHECK(length(trim(attempt_id)) > 0),
  learner_id TEXT NOT NULL CHECK(length(trim(learner_id)) > 0),
  activity_revision_id TEXT NOT NULL CHECK(length(trim(activity_revision_id)) > 0),
  revision_id TEXT NOT NULL CHECK(length(trim(revision_id)) > 0) UNIQUE,
  started_at TEXT NOT NULL CHECK(length(trim(started_at)) > 0)
) STRICT;
CREATE INDEX attempts_by_learner ON act_attempt(learner_id, started_at, attempt_id);
CREATE TABLE act_attempt_draft (
  attempt_id TEXT PRIMARY KEY CHECK(length(trim(attempt_id)) > 0) REFERENCES act_attempt(attempt_id) ON DELETE RESTRICT,
  revision_id TEXT NOT NULL CHECK(length(trim(revision_id)) > 0) UNIQUE,
  draft_version INTEGER NOT NULL CHECK(draft_version > 0),
  payload_ref TEXT NOT NULL CHECK(length(trim(payload_ref)) > 0),
  updated_at TEXT NOT NULL CHECK(length(trim(updated_at)) > 0)
) STRICT;
CREATE TABLE act_submission (
  attempt_id TEXT PRIMARY KEY CHECK(length(trim(attempt_id)) > 0) REFERENCES act_attempt(attempt_id) ON DELETE RESTRICT,
  submission_id TEXT NOT NULL CHECK(length(trim(submission_id)) > 0) UNIQUE,
  response_ref TEXT NOT NULL CHECK(length(trim(response_ref)) > 0),
  submitted_at TEXT NOT NULL CHECK(length(trim(submitted_at)) > 0)
) STRICT;
CREATE TABLE act_assessment_revision (
  revision_id TEXT PRIMARY KEY CHECK(length(trim(revision_id)) > 0),
  submission_id TEXT NOT NULL CHECK(length(trim(submission_id)) > 0) REFERENCES act_submission(submission_id) ON DELETE RESTRICT,
  revision_no INTEGER NOT NULL CHECK(revision_no > 0),
  decision_ref TEXT NOT NULL CHECK(length(trim(decision_ref)) > 0),
  reason TEXT NOT NULL CHECK(length(trim(reason)) > 0),
  recorded_at TEXT NOT NULL CHECK(length(trim(recorded_at)) > 0),
  UNIQUE(submission_id, revision_no)
) STRICT;
CREATE TABLE tutor_consent_revision (
  revision_id TEXT PRIMARY KEY CHECK(length(trim(revision_id)) > 0),
  learner_id TEXT NOT NULL CHECK(length(trim(learner_id)) > 0),
  purpose TEXT NOT NULL CHECK(length(trim(purpose)) > 0),
  revision_no INTEGER NOT NULL CHECK(revision_no > 0),
  granted INTEGER NOT NULL CHECK(granted IN (0,1)),
  recorded_at TEXT NOT NULL CHECK(length(trim(recorded_at)) > 0),
  UNIQUE(learner_id, purpose, revision_no)
) STRICT;
CREATE TABLE plan_window_outcome (
  learner_id TEXT NOT NULL CHECK(length(trim(learner_id)) > 0),
  goal_id TEXT NOT NULL CHECK(length(trim(goal_id)) > 0),
  need_id TEXT NOT NULL CHECK(length(trim(need_id)) > 0),
  window_occurrence_id TEXT NOT NULL CHECK(length(trim(window_occurrence_id)) > 0),
  omitted INTEGER NOT NULL CHECK(omitted IN (0,1)),
  cause TEXT NOT NULL CHECK(length(trim(cause)) > 0),
  policy_version TEXT NOT NULL CHECK(length(trim(policy_version)) > 0),
  PRIMARY KEY(learner_id, goal_id, need_id, window_occurrence_id)
) STRICT;
CREATE INDEX omissions_by_need ON plan_window_outcome(learner_id, goal_id, need_id) WHERE omitted = 1;
''';
