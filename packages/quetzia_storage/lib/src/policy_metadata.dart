import 'dart:collection';
import 'dart:convert';

import 'package:quetzia_contracts/quetzia_contracts.dart';

abstract final class Policy {}

enum PolicyStatus { resolved, configurationPending, unsupported }

final class PolicyMetadata {
  const PolicyMetadata({
    required this.policyId,
    required this.revisionId,
    required this.kind,
    this.selectorVersion,
    required this.payload,
    required this.payloadSchemaVersion,
    required this.sourceRef,
  });
  final EntityId<Policy> policyId;
  final RevisionId revisionId;
  final String kind;
  final String? selectorVersion;
  final Map<String, Object?> payload;
  final int payloadSchemaVersion;
  final String sourceRef;

  /// Snapshot mutable caller input before an asynchronous write is queued.
  PolicyMetadata normalized() {
    if (kind.trim().isEmpty ||
        sourceRef.trim().isEmpty ||
        payloadSchemaVersion < 1 ||
        selectorVersion != null && selectorVersion!.trim().isEmpty)
      throw const FormatException('Invalid policy metadata');
    final canonical = canonicalPayload(payload);
    if (utf8.encode(canonical).length > 1048576)
      throw const FormatException('Payload too large');
    return PolicyMetadata(
      policyId: policyId,
      revisionId: revisionId,
      kind: kind,
      selectorVersion: selectorVersion,
      payload: _freeze(jsonDecode(canonical)) as Map<String, Object?>,
      payloadSchemaVersion: payloadSchemaVersion,
      sourceRef: sourceRef,
    );
  }

  List<Object?> get sourceValues => [
    revisionId.value,
    policyId.value,
    kind,
    selectorVersion,
    canonicalPayload(payload),
    payloadSchemaVersion,
    sourceRef,
  ];
}

String canonicalPayload(Map<String, Object?> value) =>
    jsonEncode(_ordered(value, 0));
Object? _ordered(Object? value, int depth) {
  if (depth > 64) throw const FormatException('Payload nesting exceeds 64');
  if (value == null || value is String || value is bool) return value;
  if (value is num && value.isFinite) return value;
  if (value is List) return value.map((v) => _ordered(v, depth + 1)).toList();
  if (value is Map<String, Object?>) {
    return {
      for (final key in value.keys.toList()..sort())
        key: _ordered(value[key], depth + 1),
    };
  }
  throw const FormatException('Expected JSON values');
}

Object? _freeze(Object? value) {
  if (value is Map<String, Object?>)
    return UnmodifiableMapView({
      for (final entry in value.entries) entry.key: _freeze(entry.value),
    });
  if (value is List) return List<Object?>.unmodifiable(value.map(_freeze));
  return value;
}

final class PolicyResolution {
  const PolicyResolution({
    required this.metadata,
    required this.selectorVersion,
    required this.source,
    this.registryEntryId,
    this.recordedAt,
  });
  final PolicyMetadata metadata;
  final String? selectorVersion;
  final String source;
  final String? registryEntryId;
  final DateTime? recordedAt;
  PolicyStatus get status {
    if (metadata.payloadSchemaVersion != 1) return PolicyStatus.unsupported;
    if (selectorVersion == null) return PolicyStatus.configurationPending;
    if (metadata.kind == 'ADAPTIVE_V2' &&
        const ['2.0', '2.1'].contains(selectorVersion))
      return PolicyStatus.resolved;
    return PolicyStatus.unsupported;
  }

  Result<String> requireSelector() {
    final selector = selectorVersion;
    if (status == PolicyStatus.resolved && selector != null)
      return Ok(selector);
    return Err(
      ErrorCode.policyBlocked,
      'Policy configuration unavailable',
      details: {'reason': status.name},
    );
  }
}

final class PolicyConflict implements Exception {
  const PolicyConflict();
}

/// Internal, reviewed migration authority. Never supplied by product callers.
final class PolicyRegistryEntry {
  const PolicyRegistryEntry({
    required this.id,
    required this.policyId,
    required this.revisionId,
    required this.kind,
    required this.selectorVersion,
    required this.evidenceRef,
  });
  final String id;
  final EntityId<Policy> policyId;
  final RevisionId revisionId;
  final String kind;
  final String selectorVersion;
  final String evidenceRef;
}

final class PolicyRegistry {
  PolicyRegistry(Iterable<PolicyRegistryEntry> entries)
    : entries = List.unmodifiable(entries) {
    for (final entry in this.entries) {
      if (entry.id.trim().isEmpty ||
          entry.kind.trim().isEmpty ||
          entry.selectorVersion.trim().isEmpty ||
          entry.evidenceRef.trim().isEmpty ||
          _byRevision.containsKey(entry.revisionId) ||
          !_entryIds.add(entry.id))
        throw const PolicyConflict();
      _byRevision[entry.revisionId] = entry;
    }
  }
  static final production = PolicyRegistry(const []);
  final List<PolicyRegistryEntry> entries;
  final _byRevision = <RevisionId, PolicyRegistryEntry>{};
  final _entryIds = <String>{};

  PolicyResolution resolve(PolicyMetadata metadata) {
    final entry = _byRevision[metadata.revisionId];
    if (entry != null &&
        (entry.policyId != metadata.policyId ||
            entry.kind != metadata.kind ||
            metadata.selectorVersion != null &&
                metadata.selectorVersion != entry.selectorVersion))
      throw const PolicyConflict();
    final declared = metadata.selectorVersion;
    return PolicyResolution(
      metadata: metadata,
      selectorVersion: declared ?? entry?.selectorVersion,
      source: declared != null
          ? 'declared'
          : entry != null
          ? 'migration_registry'
          : 'missing',
      registryEntryId: declared == null ? entry?.id : null,
    );
  }
}
