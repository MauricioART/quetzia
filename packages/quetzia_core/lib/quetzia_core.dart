/// Platform-independent ports and computation for Quetzia.
library;

import 'package:quetzia_contracts/quetzia_contracts.dart';

export 'src/command_encoding.dart' show commandBytes;

abstract interface class ReadPort<Request, Response, Context extends Object> {
  Future<Result<ReadSnapshot<Response>>> read(
    Request request,
    QueryContext<Context> context,
  );
}

/// A state-changing operation whose owner handles authorization and replay.
abstract interface class DurableCommandPort<
  Request,
  Response,
  Meta extends CommandMeta
> {
  Future<Result<Response>> execute(Request request, Meta meta);
}

abstract interface class Clock {
  /// Returns the current instant in UTC.
  DateTime nowUtc();
}

abstract final class ExactThreshold {
  static const scale = 1000000;

  /// Compares a fraction in millionths to a threshold in the same units.
  static Result<bool> meets({
    required BigInt scaledNumerator,
    required BigInt denominator,
    required BigInt scaledThreshold,
  }) {
    if (denominator <= BigInt.zero) {
      return Err(ErrorCode.invalidInput, 'The denominator must be positive');
    }
    return Ok(scaledNumerator >= scaledThreshold * denominator);
  }
}
