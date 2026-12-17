import 'dial_haptics.dart';
import 'division_scheme.dart';

/// Optional, stateful rate limiter for physical-detent feedback.
///
/// The decorator forwards eligible events synchronously to [delegate] and
/// drops requests that fall within the current cooldown. It never queues
/// feedback or changes rotary values, division events, or renderer state.
///
/// Major and secondary-major events use [minimumInterval]. Minor events use
/// [minimumMinorInterval], which defaults to twice the general interval.
/// This favors major divisions under sustained load without violating the
/// global interval. It cannot guarantee that a particular major event is
/// forwarded, since events are delivered individually rather than in batches.
///
/// Retain one instance per dial across widget rebuilds. Sharing an instance
/// intentionally makes the dials share a feedback cadence.
final class ThrottledDialHaptics implements DialHaptics {
  /// Creates a best-effort dispatcher with a monotonic elapsed-time clock.
  ///
  /// [clock] is optional and primarily useful for deterministic tests. Its
  /// values must be nondecreasing. Both intervals must be nonnegative, and
  /// [minimumMinorInterval] must be at least [minimumInterval].
  ThrottledDialHaptics({
    this.delegate = const FlutterDialHaptics(),
    this.minimumInterval = const Duration(milliseconds: 40),
    Duration? minimumMinorInterval,
    Duration Function()? clock,
  }) : minimumMinorInterval = minimumMinorInterval ?? minimumInterval * 2,
       _clock = clock ?? _monotonicClock() {
    if (minimumInterval.isNegative ||
        this.minimumMinorInterval < minimumInterval) {
      throw ArgumentError('Invalid haptic cadence intervals.');
    }
  }

  /// The dispatcher receiving accepted requests.
  final DialHaptics delegate;

  /// Minimum time between any two forwarded requests.
  final Duration minimumInterval;

  /// Minimum time since the last forwarded request before a minor event can
  /// be forwarded. Use [minimumInterval] for uniform throttling.
  final Duration minimumMinorInterval;

  final Duration Function() _clock;
  Duration? _cooldownAnchor;

  static Duration Function() _monotonicClock() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsed;
  }

  @override
  void trigger(
    DialDivisionEvent event,
    DialHapticsConfiguration configuration,
  ) {
    // Ineligible feedback must not consume the cooldown or reach a delegate.
    if (!configuration.enabled ||
        configuration.strengthFor(event.level) == DialHapticStrength.off) {
      return;
    }

    final now = _clock();
    final last = _cooldownAnchor;
    if (last != null) {
      // Defensively rebase an injected clock that regresses. Drop this event
      // rather than allowing a backward timestamp to cause a burst.
      if (now < last) {
        _cooldownAnchor = now;
        return;
      }
      final interval = event.level == DialDivisionLevel.minor
          ? minimumMinorInterval
          : minimumInterval;
      if (now - last < interval) return;
    }

    // Record before forwarding so even a reentrant delegate sees the gate.
    // This measures attempted dispatches, not hardware playback.
    _cooldownAnchor = now;
    delegate.trigger(event, configuration);
  }
}
