import 'package:flutter/widgets.dart';

import 'division_scheme.dart';
import 'precision_dial_theme.dart';

/// Immutable state supplied to a renderer. It contains no gesture controller
/// and cannot mutate the dial's value.
@immutable
class PrecisionDialRenderState {
  /// Creates the renderer snapshot for one build.
  const PrecisionDialRenderState({
    required this.value,
    int? physicalDetent,
    required this.rotationRadians,
    required this.divisionsPerRotation,
    required this.divisionScheme,
    required this.enabled,
  }) : physicalDetent = physicalDetent ?? value;

  /// Parent-supplied signed cumulative detent position.
  final int value;

  /// Accepted cumulative physical detents; equals [value] without acceleration.
  final int physicalDetent;

  /// Wrapped physical visual angle in radians, including the configured offset.
  final double rotationRadians;

  /// Number of operational detents per revolution.
  final int divisionsPerRotation;

  /// Division classification used by the rendered graduations.
  final DivisionScheme divisionScheme;

  /// Whether input is currently enabled.
  final bool enabled;
}

/// Rendering extension point. Implementations may use Canvas, custom painters,
/// images, textures or application-owned GLSL shaders.
abstract interface class PrecisionDialRenderer {
  /// Builds presentation from the immutable state and supplied theme.
  /// Rotary gestures and controlled position remain owned by the dial.
  Widget build(
    BuildContext context,
    PrecisionDialRenderState state,
    PrecisionDialTheme theme,
  );
}
