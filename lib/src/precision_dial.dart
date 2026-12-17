import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'angular_velocity_tracker.dart';
import 'detent_acceleration.dart';
import 'dial_haptics.dart';
import 'division_scheme.dart';
import 'precision_dial_renderer.dart';
import 'precision_dial_theme.dart';
import 'rendering/default_precision_dial_renderer.dart';

/// A controlled rotary input with a fixed outer scale and rotating inner disc.
class PrecisionDial extends StatefulWidget {
  /// Creates a controlled dial with optional inclusive detent bounds.
  const PrecisionDial({
    super.key,
    required this.value,
    required this.onChanged,
    this.minValue,
    this.maxValue,
    this.onDivisionCrossed,
    this.acceleration,
    this.onAccelerationSample,
    this.onCenterPressed,
    this.centerButtonDiameterFraction = 0.45,
    this.centerButtonSemanticLabel = 'Dial center button',
    this.divisionsPerRotation = 60,
    this.rotationOffsetTurns = 0,
    this.divisionScheme = const DivisionScheme(
      majorInterval: 5,
      secondaryMajorInterval: 15,
    ),
    this.hapticsConfiguration = const DialHapticsConfiguration(),
    this.haptics = const FlutterDialHaptics(),
    this.theme = const PrecisionDialTheme(),
    this.renderer,
    this.size = 280,
    this.enabled = true,
    this.semanticLabel = 'Rotary dial',
  }) : assert(divisionsPerRotation > 0),
       assert(size > 0),
       assert(
         centerButtonDiameterFraction > 0 && centerButtonDiameterFraction < 1,
       ),
       assert(minValue == null || value >= minValue),
       assert(maxValue == null || value <= maxValue);

  /// Cumulative detent count. It does not wrap at a full rotation.
  final int value;

  /// Inclusive lower detent bound, or null for unrestricted travel.
  final int? minValue;

  /// Inclusive upper detent bound, or null for unrestricted travel.
  final int? maxValue;

  /// Requests a new cumulative value; the parent must rebuild with it.
  final ValueChanged<int> onChanged;

  /// Called once per crossed logical detent, including accelerated crossings.
  /// All crossings for a sample precede [onChanged]. Without acceleration,
  /// each event precedes its corresponding haptic call.
  final ValueChanged<DialDivisionEvent>? onDivisionCrossed;

  /// Optional velocity-sensitive gain policy; null preserves 1× tracking.
  final DetentAcceleration? acceleration;

  /// Optional diagnostics for accelerated pointer updates (not semantic steps).
  final ValueChanged<DetentAccelerationSample>? onAccelerationSample;

  /// Optional center button, independent of the surrounding rotary input.
  /// A touch beginning inside this region cannot produce rotary detents.
  final VoidCallback? onCenterPressed;

  /// Center button diameter as a fraction of the entire dial diameter.
  final double centerButtonDiameterFraction;

  /// Accessibility label for the optional center button.
  final String centerButtonSemanticLabel;

  /// Positive number of operational detents per complete revolution.
  final int divisionsPerRotation;

  /// Visual angular offset in turns, independent of detent value and bounds.
  final double rotationOffsetTurns;

  /// Classification of cumulative detents and rendered scale divisions.
  final DivisionScheme divisionScheme;

  /// Feedback configuration passed to [haptics] for each physical detent.
  final DialHapticsConfiguration hapticsConfiguration;

  /// Feedback dispatcher, independently injectable for tests or applications.
  final DialHaptics haptics;

  /// Visual parameters supplied to the renderer.
  final PrecisionDialTheme theme;

  /// Optional renderer; defaults to [CanvasPrecisionDialRenderer].
  final PrecisionDialRenderer? renderer;

  /// Requested square diameter in logical pixels, subject to layout.
  final double size;

  /// Whether rotary gestures, semantic steps, and center taps are enabled.
  final bool enabled;

  /// Accessible label for the rotary input.
  final String semanticLabel;

  @override
  State<PrecisionDial> createState() => _PrecisionDialState();
}

class _PrecisionDialState extends State<PrecisionDial> {
  /// Fixed angular sample resolution per revolution (0.0003 degrees per unit).
  static const int _unitsPerRotation = 1200000;

  /// Previous quantized absolute touch angle, or null outside a gesture.
  int? _lastAngle;

  /// Unreported travel in scaled units; one detent is [_unitsPerRotation].
  /// Bounded to half a detent, independent of the configured division count.
  int _remainder = 0;

  /// Authoritative cumulative integer detent position.
  int _reportedValue = 0;

  /// Accepted physical detents, independent of accelerated logical position.
  int _physicalDetent = 0;

  final _velocityTracker = AngularVelocityTracker(
    unitsPerRotation: _unitsPerRotation,
  );

  @override
  void initState() {
    super.initState();
    _reportedValue = widget.value;
    _physicalDetent = widget.value;
  }

  @override
  void didUpdateWidget(covariant PrecisionDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    final resolutionChanged =
        widget.divisionsPerRotation != oldWidget.divisionsPerRotation;
    final accelerationToggled =
        (widget.acceleration == null) != (oldWidget.acceleration == null);
    final accelerationChanged = widget.acceleration != oldWidget.acceleration;
    final boundsChanged =
        widget.minValue != oldWidget.minValue ||
        widget.maxValue != oldWidget.maxValue;
    final externalValue =
        widget.value != _reportedValue &&
        (widget.value != oldWidget.value || widget.acceleration != null);
    if (resolutionChanged ||
        accelerationToggled ||
        widget.rotationOffsetTurns != oldWidget.rotationOffsetTurns ||
        (widget.acceleration != null && widget.enabled != oldWidget.enabled)) {
      _resetGesture();
    }
    if (resolutionChanged || accelerationToggled || externalValue) {
      _physicalDetent = widget.value;
    }
    if (resolutionChanged ||
        boundsChanged ||
        externalValue ||
        accelerationToggled) {
      _remainder = 0;
      _reportedValue = widget.value;
      _velocityTracker.reset();
    } else if (accelerationChanged) {
      _velocityTracker.reset();
    }
  }

  /// Quantizes the absolute touch angle once at the input boundary.
  int _angleAt(Offset localPosition, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radians = math.atan2(
      localPosition.dy - center.dy,
      localPosition.dx - center.dx,
    );
    return (radians * _unitsPerRotation / (2 * math.pi)).round() %
        _unitsPerRotation;
  }

  /// Starts a gesture without retaining fractional travel from an earlier one.
  void _onPanStart(DragStartDetails details, Size size) {
    if (!widget.enabled) return;
    _remainder = 0;
    _lastAngle = _angleAt(details.localPosition, size);
    _velocityTracker.reset(details.sourceTimeStamp);
  }

  /// Converts the shortest signed angular displacement into detent travel.
  void _onPanUpdate(DragUpdateDetails details, Size size) {
    if (!widget.enabled || _lastAngle == null) return;
    final angle = _angleAt(details.localPosition, size);
    var delta = angle - _lastAngle!;
    // Unwrap successive samples; travel must be less than half a turn.
    if (delta > _unitsPerRotation ~/ 2) {
      delta -= _unitsPerRotation;
    } else if (delta < -_unitsPerRotation ~/ 2) {
      delta += _unitsPerRotation;
    }
    _lastAngle = angle;

    final acceleration = widget.acceleration;
    if (acceleration != null) {
      _onAcceleratedUpdate(delta, details.sourceTimeStamp, acceleration);
      return;
    }

    // Scale travel instead of dividing the sample grid into detents.
    // This supports division counts that do not divide the grid evenly.
    var travel = _remainder + delta * widget.divisionsPerRotation;
    final lower = widget.minValue;
    final upper = widget.maxValue;
    if (lower != null) {
      travel = math.max(travel, (lower - _reportedValue) * _unitsPerRotation);
    }
    if (upper != null) {
      travel = math.min(travel, (upper - _reportedValue) * _unitsPerRotation);
    }
    // Euclidean remainder gives nearest-detent rounding, ties toward +infinity.
    final shifted = travel + _unitsPerRotation ~/ 2;
    final steps = (shifted - shifted % _unitsPerRotation) ~/ _unitsPerRotation;
    _remainder = travel - steps * _unitsPerRotation;
    _reportValue(_reportedValue + steps);
  }

  /// Rounds at the physical detent grid, then applies integer logical gain.
  void _onAcceleratedUpdate(
    int delta,
    Duration? timestamp,
    DetentAcceleration acceleration,
  ) {
    final sample = _velocityTracker.sample(
      delta: delta,
      timestamp: timestamp,
      policy: acceleration,
    );
    final multiplier = sample.multiplier;
    final lower = widget.minValue;
    final upper = widget.maxValue;

    // A final partial logical jump still consumes one physical detent. Clip
    // physical travel before rounding so overshoot cannot accumulate.
    var travel = _remainder + delta * widget.divisionsPerRotation;
    if (lower != null) {
      final distance = _reportedValue - lower;
      final limit = _ceilDivide(distance, multiplier);
      travel = math.max(travel, -limit * _unitsPerRotation);
    }
    if (upper != null) {
      final distance = upper - _reportedValue;
      final limit = _ceilDivide(distance, multiplier);
      travel = math.min(travel, limit * _unitsPerRotation);
    }
    final shifted = travel + _unitsPerRotation ~/ 2;
    final steps = (shifted - shifted % _unitsPerRotation) ~/ _unitsPerRotation;
    _remainder = travel - steps * _unitsPerRotation;

    var next = _reportedValue + steps * multiplier;
    if (lower != null) next = math.max(lower, next);
    if (upper != null) next = math.min(upper, next);

    // Discard residual travel when physically arriving at a hard stop,
    // including a partial logical jump. Reverse travel starts immediately.
    if ((steps < 0 && next == lower) || (steps > 0 && next == upper)) {
      _remainder = 0;
    }
    _reportAccelerated(next, steps, multiplier);
    widget.onAccelerationSample?.call(
      DetentAccelerationSample(
        motion: sample.motion,
        multiplier: multiplier,
        physicalSteps: steps,
        physicalDetent: _physicalDetent,
        logicalValue: _reportedValue,
      ),
    );
  }

  int _ceilDivide(int numerator, int denominator) =>
      numerator ~/ denominator + (numerator % denominator == 0 ? 0 : 1);

  /// Emits every accepted logical crossing but only one haptic per physical
  /// detent. The two coordinate systems coincide until gain is applied.
  void _reportAccelerated(int nextValue, int steps, int multiplier) {
    if (nextValue == _reportedValue) return;

    final direction = steps.sign;
    var logical = _reportedValue;
    for (var i = 0; i < steps.abs(); i++) {
      final destination = direction > 0
          ? math.min(nextValue, logical + multiplier)
          : math.max(nextValue, logical - multiplier);
      final onCrossed = widget.onDivisionCrossed;
      if (onCrossed != null) {
        for (
          var detent = logical + direction;
          direction > 0 ? detent <= destination : detent >= destination;
          detent += direction
        ) {
          onCrossed(
            DialDivisionEvent(
              detent: detent,
              level: widget.divisionScheme.classify(detent),
              direction: direction,
            ),
          );
        }
      }
      logical = destination;
      _physicalDetent += direction;
      widget.haptics.trigger(
        DialDivisionEvent(
          detent: _physicalDetent,
          level: widget.divisionScheme.classify(_physicalDetent),
          direction: direction,
        ),
        widget.hapticsConfiguration,
      );
    }
    _reportedValue = nextValue;
    widget.onChanged(nextValue);
  }

  /// Applies one accessibility detent within the inclusive travel bounds.
  void _step(int direction) {
    final next = widget.value + direction;
    final lower = widget.minValue;
    final upper = widget.maxValue;
    if ((lower != null && next < lower) || (upper != null && next > upper)) {
      return;
    }
    _resetGesture();
    if (widget.acceleration == null) {
      _reportValue(next);
    } else {
      _reportAccelerated(next, direction, 1);
    }
  }

  /// Reports each crossed integer detent and its corresponding feedback.
  void _reportValue(int nextValue) {
    if (nextValue == _reportedValue) return;

    final direction = nextValue > _reportedValue ? 1 : -1;
    for (
      var detent = _reportedValue + direction;
      direction > 0 ? detent <= nextValue : detent >= nextValue;
      detent += direction
    ) {
      final event = DialDivisionEvent(
        detent: detent,
        level: widget.divisionScheme.classify(detent),
        direction: direction,
      );
      widget.onDivisionCrossed?.call(event);
      widget.haptics.trigger(event, widget.hapticsConfiguration);
    }
    _reportedValue = nextValue;
    widget.onChanged(nextValue);
  }

  /// Discards transient touch state without changing the reported position.
  void _resetGesture() {
    _lastAngle = null;
    _remainder = 0;
    _velocityTracker.reset();
  }

  /// Ends a gesture and discards unreported fractional travel.
  void _onPanEnd(DragEndDetails details) => _resetGesture();

  @override
  Widget build(BuildContext context) {
    final physicalDetent =
        widget.acceleration != null && widget.value == _reportedValue
        ? _physicalDetent
        : widget.value;
    final state = PrecisionDialRenderState(
      value: widget.value,
      physicalDetent: physicalDetent,
      rotationRadians:
          ((physicalDetent % widget.divisionsPerRotation) /
                  widget.divisionsPerRotation +
              widget.rotationOffsetTurns) %
          1 *
          (math.pi * 2),
      divisionsPerRotation: widget.divisionsPerRotation,
      divisionScheme: widget.divisionScheme,
      enabled: widget.enabled,
    );
    final renderer = widget.renderer ?? const CanvasPrecisionDialRenderer();

    final canIncrease =
        widget.enabled &&
        (widget.maxValue == null || widget.value < widget.maxValue!);
    final canDecrease =
        widget.enabled &&
        (widget.minValue == null || widget.value > widget.minValue!);

    return SizedBox.square(
      dimension: widget.size,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final rotary = Semantics(
            label: widget.semanticLabel,
            value: '${widget.value}',
            increasedValue: canIncrease ? '${widget.value + 1}' : null,
            decreasedValue: canDecrease ? '${widget.value - 1}' : null,
            slider: true,
            enabled: widget.enabled,
            onIncrease: canIncrease ? () => _step(1) : null,
            onDecrease: canDecrease ? () => _step(-1) : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: widget.enabled
                  ? (details) => _onPanStart(details, size)
                  : null,
              onPanUpdate: widget.enabled
                  ? (details) => _onPanUpdate(details, size)
                  : null,
              onPanEnd: _onPanEnd,
              onPanCancel: _resetGesture,
              child: ExcludeSemantics(
                child: renderer.build(context, state, widget.theme),
              ),
            ),
          );

          if (widget.onCenterPressed == null) return rotary;

          // The clipped overlay claims center touches at pointer-down.
          // The rotary recognizer never participates in those gestures.
          return Stack(
            alignment: Alignment.center,
            fit: StackFit.expand,
            children: [
              rotary,
              Align(
                child: ClipPath(
                  clipper: const ShapeBorderClipper(shape: CircleBorder()),
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox.square(
                    dimension:
                        math.min(size.width, size.height) *
                        widget.centerButtonDiameterFraction,
                    child: Semantics(
                      label: widget.centerButtonSemanticLabel,
                      button: true,
                      enabled: widget.enabled,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.enabled ? widget.onCenterPressed : null,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
