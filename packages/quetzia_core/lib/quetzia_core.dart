/// Platform-independent ports and computation for Quetzia.
library;

import 'package:quetzia_contracts/quetzia_contracts.dart';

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
