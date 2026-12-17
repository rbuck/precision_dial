/// The magnitude and direction of a measured angular motion sample.
///
/// Angular velocity is expressed in gradians per second (400 grad per turn),
/// independently of the number of configured detents.
final class DetentMotion {
  /// A measured sample in the policy's coordinate system.
  const DetentMotion({
    required this.angularVelocity,
    required this.direction,
    required this.previousMultiplier,
  });

  /// Filtered, nonnegative angular speed in gradians per second.
  final int angularVelocity;

  /// Angular direction: +1 clockwise, -1 counterclockwise, or 0 stationary.
  final int direction;

  /// Prior selected gain, or 1 after a motion reset.
  final int previousMultiplier;
}

/// An immutable policy for selecting a positive integer gain per physical
/// detent. Policies are evaluated only for valid, ongoing motion samples.
///
/// The dial owns timing, filtering, direction resets, bounds, and remainder
/// accumulation. A policy should not retain gesture state or produce side
/// effects. Reusing a policy instance across rebuilds is recommended.
abstract class DetentAcceleration {
  /// Creates a stateless gain policy.
  const DetentAcceleration();

  /// Smoothing time constant; zero selects the instantaneous velocity.
  Duration get smoothingWindow => const Duration(milliseconds: 60);

  /// A pause of at least this duration resets acceleration.
  Duration get inactivityTimeout => const Duration(milliseconds: 180);

  /// Selects a positive logical-detent multiplier for the supplied motion.
  int multiplierFor(DetentMotion motion);
}

/// A hysteretic transition into a higher integer multiplier.
///
/// Velocities use gradians per second. Enter at or above [enterVelocity];
/// leave at or below [exitVelocity].
final class AccelerationTier {
  /// Defines a higher gain with separate entry and exit thresholds.
  const AccelerationTier({
    required this.enterVelocity,
    required this.exitVelocity,
    required this.multiplier,
  }) : assert(enterVelocity > 0),
       assert(exitVelocity >= 0 && exitVelocity < enterVelocity),
       assert(multiplier > 1);

  /// Inclusive entry speed in grad/s.
  final int enterVelocity;

  /// Inclusive exit speed in grad/s, less than [enterVelocity].
  final int exitVelocity;

  /// Positive integer gain, greater than one.
  final int multiplier;

  @override
  bool operator ==(Object other) =>
      other is AccelerationTier &&
      other.enterVelocity == enterVelocity &&
      other.exitVelocity == exitVelocity &&
      other.multiplier == multiplier;

  @override
  int get hashCode => Object.hash(enterVelocity, exitVelocity, multiplier);
}

/// A configurable, ordered set of integer acceleration tiers.
///
/// A speed below the first tier uses 1×. Enter and exit velocities, and
/// multipliers must increase strictly from one tier to the next. An empty
/// tier list is valid and always selects 1×.
final class ThresholdAcceleration extends DetentAcceleration {
  /// Copies and validates the ordered tiers and timing parameters.
  ThresholdAcceleration({
    required Iterable<AccelerationTier> tiers,
    this.smoothingWindow = const Duration(milliseconds: 60),
    this.inactivityTimeout = const Duration(milliseconds: 180),
  }) : tiers = List<AccelerationTier>.unmodifiable(tiers) {
    if (smoothingWindow.isNegative || inactivityTimeout <= Duration.zero) {
      throw ArgumentError('Invalid acceleration timing configuration.');
    }
    var previousEnter = 0;
    var previousExit = -1;
    var previousMultiplier = 1;
    for (final tier in this.tiers) {
      if (tier.enterVelocity <= previousEnter ||
          tier.exitVelocity <= previousExit ||
          tier.exitVelocity >= tier.enterVelocity ||
          tier.multiplier <= previousMultiplier) {
        throw ArgumentError('Acceleration tiers must be strictly increasing.');
      }
      previousEnter = tier.enterVelocity;
      previousExit = tier.exitVelocity;
      previousMultiplier = tier.multiplier;
    }
  }

  /// Immutable acceleration tiers in strictly increasing order.
  final List<AccelerationTier> tiers;

  @override
  final Duration smoothingWindow;

  @override
  final Duration inactivityTimeout;

  @override
  int multiplierFor(DetentMotion motion) {
    if (motion.angularVelocity == 0) return 1;

    var active = tiers.indexWhere(
      (tier) => tier.multiplier == motion.previousMultiplier,
    );
    while (active >= 0 &&
        motion.angularVelocity <= tiers[active].exitVelocity) {
      active--;
    }
    while (active + 1 < tiers.length &&
        motion.angularVelocity >= tiers[active + 1].enterVelocity) {
      active++;
    }
    return active < 0 ? 1 : tiers[active].multiplier;
  }

  // Equivalent configurations can be recreated by a controlled parent
  // without resetting the dial's motion history on every rebuild.
  @override
  bool operator ==(Object other) {
    if (other is! ThresholdAcceleration ||
        other.smoothingWindow != smoothingWindow ||
        other.inactivityTimeout != inactivityTimeout ||
        other.tiers.length != tiers.length) {
      return false;
    }
    for (var i = 0; i < tiers.length; i++) {
      if (other.tiers[i] != tiers[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(smoothingWindow, inactivityTimeout, Object.hashAll(tiers));
}

/// Diagnostic snapshot of an accelerated pointer update, after travel limits
/// have been applied. The multiplier is the requested gain, not necessarily
/// the actual logical change of the final detent at a hard stop.
final class DetentAccelerationSample {
  /// Records the outcome of one accelerated pointer update.
  const DetentAccelerationSample({
    required this.motion,
    required this.multiplier,
    required this.physicalSteps,
    required this.physicalDetent,
    required this.logicalValue,
  });

  /// Motion presented to the policy (or measured for a forced 1× sample).
  final DetentMotion motion;

  /// The selected positive integer multiplier.
  final int multiplier;

  /// Signed physical detents accepted during this update.
  final int physicalSteps;

  /// Cumulative physical position after the accepted travel.
  final int physicalDetent;

  /// Cumulative logical value requested after the accepted travel.
  final int logicalValue;
}
