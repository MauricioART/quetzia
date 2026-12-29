part of '../quetzia_storage.dart';

/// Library-scoped metadata adaptation and lookup. The library owner supplies
/// authenticated revisions. This port does not publish or evaluate policies.
final class PolicyPorts
    implements
        ReadPort<RevisionId, PolicyResolution, EntityId<Profile>>,
        DurableCommandPort<
          List<PolicyMetadata>,
          List<PolicyResolution>,
          CreateCommandMeta
        > {
  PolicyPorts._(this._store);
  final LibraryStore _store;

  @override
  Future<Result<List<PolicyResolution>>> execute(
    List<PolicyMetadata> request,
    CreateCommandMeta meta,
  ) {
    final store = _store;
    final denied = store._checkCommand<List<PolicyResolution>>(meta);
    if (denied != null) return Future.value(denied);
    final List<PolicyMetadata> prepared;
    try {
      if (request.length > 1000)
        throw const FormatException('Batch exceeds 1000 revisions');
      prepared = request
          .map((record) => record.normalized())
          .toList(growable: false);
    } on FormatException {
      return Future.value(
        Err(ErrorCode.invalidInput, 'Invalid policy metadata'),
      );
    }
    return store._write<List<PolicyResolution>>(
      meta,
      type: 'policy.adapt',
      target: meta.libraryId.value,
      body: {
        'records': prepared.map(
          (record) => {
            'revision_id': record.revisionId.value,
            'policy_id': record.policyId.value,
            'kind': record.kind,
            'selector_version': record.selectorVersion,
            'payload': canonicalPayload(record.payload),
            'payload_schema_version': record.payloadSchemaVersion,
            'source_ref': record.sourceRef,
          },
        ),
      },
      encode: (values) => {
        'ids': [for (final value in values) value.metadata.revisionId.value],
      },
      decode: (receipt) =>
          replayPolicies(store._writer, prepared, receipt['ids']),
      apply: (_) => Ok(
        adaptPolicies(
          store._writer,
          prepared,
          store._clock.nowUtc,
          registry: PolicyRegistry.production,
        ),
      ),
    );
  }

  @override
  Future<Result<ReadSnapshot<PolicyResolution>>> read(
    RevisionId revision,
    QueryContext<EntityId<Profile>> context,
  ) async {
    final store = _store;
    final denied = store._guard<ReadSnapshot<PolicyResolution>>();
    if (denied != null) return denied;
    if (store._closing != null) return _failure('closed');
    if (!store._validContext(context))
      return Err(ErrorCode.incompatibleContext, 'Invalid policy context');
    final pending = _read(revision);
    store._reads.add(pending);
    try {
      final result = await pending;
      return store._guard<ReadSnapshot<PolicyResolution>>() ?? result;
    } finally {
      store._reads.remove(pending);
    }
  }

  Future<Result<ReadSnapshot<PolicyResolution>>> _read(
    RevisionId revision,
  ) async {
    try {
      final rows = await _store._reader.runSelect(
        '''
 SELECT p.*,r.selector_version,r.resolution_source,r.registry_entry_id
 FROM me_policy_revision p JOIN me_selector_resolution r ON r.policy_revision_id=p.revision_id
 WHERE p.revision_id=?
 ''',
        [revision.value],
      );
      if (rows.isEmpty)
        return Err(ErrorCode.unknownReference, 'Unknown policy revision');
      final value = policyFromRow(rows.single);
      return Ok(
        ReadSnapshot(
          value: value,
          sourceRevisions: [
            RevisionRef(id: value.metadata.policyId, revisionId: revision),
          ],
        ),
      );
    } on SqliteException catch (e) {
      return LibraryStore._sqlFailure(e);
    } on FormatException {
      return _failure('invalid_record');
    }
  }
}
