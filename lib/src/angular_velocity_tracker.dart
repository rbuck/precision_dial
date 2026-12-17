import 'detent_acceleration.dart';

/// Per-gesture integer velocity estimator, internal to the widget.
///
/// Time is taken from source pointer events, never from wall-clock time.
final class AngularVelocityTracker {
  AngularVelocityTracker({required this.unitsPerRotation});

  final int unitsPerRotation;

  // Retain three fractional digits during filtering to avoid truncation at
  // high sampling frequencies. The public velocity is integer grad/s.
  int _velocityMilliGrad = 0;
  int _direction = 0;
  int _multiplier = 1;
  Duration? _lastTimestamp;
  Duration? _lastMovement;

  void reset([Duration? timestamp]) {
    _lastTimestamp = timestamp;
    _clearMotion();
  }

  void _clearMotion() {
    _velocityMilliGrad = 0;
    _direction = 0;
    _multiplier = 1;
    _lastMovement = null;
  }

  ({DetentMotion motion, int multiplier}) sample({
    required int delta,
    required Duration? timestamp,
    required DetentAcceleration policy,
  }) {
    final previousTimestamp = _lastTimestamp;
    _lastTimestamp = timestamp;
    final direction = delta.sign;
    final timeout = policy.inactivityTimeout;
    final window = policy.smoothingWindow;
    if (timeout <= Duration.zero || window.isNegative) {
      throw ArgumentError('Invalid acceleration timing configuration.');
    }
    if (timestamp == null ||
        previousTimestamp == null ||
        timestamp <= previousTimestamp ||
        timestamp - previousTimestamp >= timeout) {
      _clearMotion();
      return _snapshot(direction);
    }

    final elapsed = (timestamp - previousTimestamp).inMicroseconds;
    final lastMovement = _lastMovement;
    if (lastMovement != null && timestamp - lastMovement >= timeout) {
      _clearMotion();
    }
    if (direction == 0 && _direction == 0) return _snapshot(0);

    final instantaneous =
        delta.abs() *
        400000 *
        Duration.microsecondsPerSecond ~/
        (unitsPerRotation * elapsed);
    // Reversal (or the beginning of a new motion) always starts at 1×.
    if (direction != 0 && direction != _direction) {
      _clearMotion();
      _direction = direction;
      _velocityMilliGrad = instantaneous;
      _lastMovement = timestamp;
      return _snapshot(direction);
    }
    if (direction != 0) _lastMovement = timestamp;

    final smoothing = window.inMicroseconds;
    _velocityMilliGrad =
        (_velocityMilliGrad * smoothing + instantaneous * elapsed) ~/
        (smoothing + elapsed);
    final motion = DetentMotion(
      angularVelocity: _velocityMilliGrad ~/ 1000,
      direction: direction,
      previousMultiplier: _multiplier,
    );
    final multiplier = policy.multiplierFor(motion);
    if (multiplier < 1) {
      throw ArgumentError.value(multiplier, 'multiplier', 'Must be positive');
    }
    _multiplier = multiplier;
    return (motion: motion, multiplier: multiplier);
  }

  ({DetentMotion motion, int multiplier}) _snapshot(int direction) => (
    motion: DetentMotion(
      angularVelocity: _velocityMilliGrad ~/ 1000,
      direction: direction,
      previousMultiplier: _multiplier,
    ),
    multiplier: _multiplier,
  );
}
