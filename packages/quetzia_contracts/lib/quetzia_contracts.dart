/// Shared value contracts for Quetzia modules.
library;

final _uuid = RegExp(r'^[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$');

String _canonicalUuid(String value) {
  if (value.length != 36 || !_uuid.hasMatch(value)) {
    throw const FormatException('Expected a UUID');
  }
  return value.toLowerCase();
}

String _nonBlankId(String value) {
  if (value.trim().isEmpty) {
    throw const FormatException('Expected a non-blank identifier');
  }
  return value;
}

abstract class _Identifier {
  const _Identifier(this.value);

  final String value;

  @override
  bool operator ==(Object other) =>
      other is _Identifier &&
      other.runtimeType == runtimeType &&
      other.value == value;

  @override
  int get hashCode => Object.hash(runtimeType, value);
}

sealed class LocalId extends _Identifier {
  LocalId._(String value) : super(_canonicalUuid(value));
}

final class LibraryId extends LocalId {
  LibraryId(String value) : super._(value);
}

final class LearnerId extends LocalId {
  LearnerId(String value) : super._(value);
}

/// The type parameter distinguishes identities owned by different domains.
final class EntityId<Kind extends Object> extends LocalId {
  EntityId(String value) : super._(value);
}

final class RevisionId extends LocalId {
  RevisionId(String value) : super._(value);
}

final class ActorId extends _Identifier {
  ActorId(String value) : super(_nonBlankId(value));
}

final class OperationId extends _Identifier {
  OperationId(String value) : super(_nonBlankId(value));
}

final class RevisionRef<Kind extends Object> {
  const RevisionRef({required this.id, required this.revisionId});

  final EntityId<Kind> id;
  final RevisionId revisionId;

  @override
  bool operator ==(Object other) =>
      other is RevisionRef<Object> &&
      other.id == id &&
      other.revisionId == revisionId;

  @override
  int get hashCode => Object.hash(id, revisionId);
}

/// Stable domain-facing codes carried by expected failures.
enum ErrorCode {
  invalidInput('INVALID_INPUT'),
  unknownReference('UNKNOWN_REFERENCE'),
  permissionDenied('PERMISSION_DENIED'),
  invalidState('INVALID_STATE'),
  incompatibleContext('INCOMPATIBLE_CONTEXT'),
  policyBlocked('POLICY_BLOCKED'),
  revisionConflict('REVISION_CONFLICT'),
  idempotencyConflict('IDEMPOTENCY_CONFLICT'),
  providerUnavailable('PROVIDER_UNAVAILABLE'),
  storageError('STORAGE_ERROR'),
  cancelled('CANCELLED');

  const ErrorCode(this.value);

  final String value;
}

sealed class Result<T> {
  const Result();
}

final class Ok<T> extends Result<T> {
  Ok(this.value, {Iterable<String> warnings = const []})
    : warnings = List.unmodifiable(warnings);

  final T value;
  final List<String> warnings;
}

final class Err<T> extends Result<T> {
  Err(this.code, this.message, {Map<String, Object?> details = const {}})
    : details = Map.unmodifiable(details);

  final ErrorCode code;
  final String message;

  /// Owners supply immutable domain values for these diagnostic fields.
  final Map<String, Object?> details;
}

final class Page<T> {
  Page({required Iterable<T> items, this.nextCursor, required this.truncated})
    : items = List.unmodifiable(items);

  final List<T> items;
  final String? nextCursor;
  final bool truncated;
}
