import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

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

  /// Called once per crossed detent, before the corresponding haptic call.
  /// All crossings for a sample precede [onChanged].
  final ValueChanged<DialDivisionEvent>? onDivisionCrossed;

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

  /// Feedback configuration passed to [haptics] for every crossed detent.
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

  @override
  void initState() {
    super.initState();
    _reportedValue = widget.value;
  }

  @override
  void didUpdateWidget(covariant PrecisionDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.divisionsPerRotation != oldWidget.divisionsPerRotation ||
        widget.rotationOffsetTurns != oldWidget.rotationOffsetTurns) {
      _resetGesture();
    }
    if (widget.divisionsPerRotation != oldWidget.divisionsPerRotation ||
        widget.minValue != oldWidget.minValue ||
        widget.maxValue != oldWidget.maxValue ||
        (widget.value != oldWidget.value && widget.value != _reportedValue)) {
      _remainder = 0;
      _reportedValue = widget.value;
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

  /// Applies one accessibility detent within the inclusive travel bounds.
  void _step(int direction) {
    final next = widget.value + direction;
    final lower = widget.minValue;
    final upper = widget.maxValue;
    if ((lower != null && next < lower) || (upper != null && next > upper)) {
      return;
    }
    _resetGesture();
    _reportValue(next);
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
  }

  /// Ends a gesture and discards unreported fractional travel.
  void _onPanEnd(DragEndDetails details) => _resetGesture();

  @override
  Widget build(BuildContext context) {
    final state = PrecisionDialRenderState(
      value: widget.value,
      rotationRadians:
          ((widget.value % widget.divisionsPerRotation) /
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
