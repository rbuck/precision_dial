import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../division_scheme.dart';
import '../precision_dial_renderer.dart';
import '../precision_dial_theme.dart';

/// Default Canvas renderer with stationary graduations and a rotating disc.
/// Can also be composed inside application-defined renderers.
class CanvasPrecisionDialRenderer implements PrecisionDialRenderer {
  /// Creates the default renderer without external assets.
  const CanvasPrecisionDialRenderer();

  @override
  Widget build(
    BuildContext context,
    PrecisionDialRenderState state,
    PrecisionDialTheme theme,
  ) {
    return CustomPaint(
      painter: _PrecisionDialPainter(state, theme),
      child: const SizedBox.expand(),
    );
  }
}

class _PrecisionDialPainter extends CustomPainter {
  const _PrecisionDialPainter(this.state, this.theme);

  final PrecisionDialRenderState state;
  final PrecisionDialTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final diameter = math.min(size.width, size.height);
    final center = Offset(size.width / 2, size.height / 2);
    final unit = diameter;
    final radius = diameter / 2;

    final background = Paint()..color = theme.backgroundColor;
    canvas.drawCircle(center, radius, background);

    // Fixed outer graduated track and fixed outer markings.
    final outerTrackRadius = radius * 0.855;
    canvas.drawCircle(
      center,
      outerTrackRadius,
      Paint()
        ..color = theme.outerTrackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * theme.outerRingWidth,
    );

    final outerTickRadius = radius * 0.965;
    for (var i = 0; i < state.divisionsPerRotation; i++) {
      final level = state.divisionScheme.classify(i);
      final isMajor = level != DialDivisionLevel.minor;
      final length = switch (level) {
        DialDivisionLevel.minor => 0.035,
        DialDivisionLevel.major => 0.075,
        DialDivisionLevel.secondaryMajor => 0.095,
      };
      final angle = -math.pi / 2 + i * math.pi * 2 / state.divisionsPerRotation;
      final start = outerTickRadius - unit * length;
      final end = outerTickRadius;
      final p1 =
          center + Offset(math.cos(angle) * start, math.sin(angle) * start);
      final p2 = center + Offset(math.cos(angle) * end, math.sin(angle) * end);
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = isMajor ? theme.majorTickColor : theme.outerTickColor
          ..strokeWidth = unit * (isMajor ? 0.007 : 0.0035)
          ..strokeCap = StrokeCap.round,
      );
    }

    // Inner disc rotates independently beneath the stationary outer scale.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(state.rotationRadians);
    final discRadius = radius * 0.79;
    canvas.drawCircle(
      Offset.zero,
      discRadius,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                theme.innerDiscColor.withValues(alpha: 0.82),
                theme.innerDiscColor,
                theme.innerRimColor,
              ],
              stops: const [0.0, 0.82, 1.0],
            ).createShader(
              Rect.fromCircle(center: Offset.zero, radius: discRadius),
            ),
    );
    canvas.drawCircle(
      Offset.zero,
      discRadius * 0.965,
      Paint()
        ..color = theme.innerRimColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * theme.innerRimWidth,
    );

    final innerCount = state.divisionsPerRotation;
    final innerTickRadius = discRadius * 0.91;
    for (var i = 0; i < innerCount; i++) {
      final level = state.divisionScheme.classify(i);
      final length = switch (level) {
        DialDivisionLevel.minor => 0.026,
        DialDivisionLevel.major => 0.045,
        DialDivisionLevel.secondaryMajor => 0.06,
      };
      final angle = -math.pi / 2 + i * math.pi * 2 / innerCount;
      final start = innerTickRadius - unit * length;
      final end = innerTickRadius;
      canvas.drawLine(
        Offset(math.cos(angle) * start, math.sin(angle) * start),
        Offset(math.cos(angle) * end, math.sin(angle) * end),
        Paint()
          ..color = theme.innerTickColor.withValues(
            alpha: level == DialDivisionLevel.minor ? 0.48 : 0.85,
          )
          ..strokeWidth = unit * 0.006
          ..strokeCap = StrokeCap.round,
      );
    }

    // Shallow concave centre: broad, restrained tonal transition.
    canvas.drawCircle(
      Offset.zero,
      discRadius * 0.57,
      Paint()
        ..shader =
            RadialGradient(
              center: const Alignment(-0.28, -0.32),
              radius: 0.95,
              colors: [
                theme.recessHighlightColor,
                theme.innerDiscColor.withValues(alpha: 0.05),
                theme.backgroundColor.withValues(alpha: 0.16),
              ],
              stops: const [0.0, 0.55, 1.0],
            ).createShader(
              Rect.fromCircle(center: Offset.zero, radius: discRadius * 0.57),
            ),
    );
    canvas.restore();

    // Fixed index marker at twelve o'clock.
    final markerTop = center.dy - radius * 0.99;
    canvas.drawLine(
      Offset(center.dx, markerTop),
      Offset(center.dx, center.dy - radius * 0.91),
      Paint()
        ..color = theme.indexColor
        ..strokeWidth = unit * 0.009
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PrecisionDialPainter oldDelegate) {
    return oldDelegate.state.value != state.value ||
        oldDelegate.state.rotationRadians != state.rotationRadians ||
        oldDelegate.state.divisionsPerRotation != state.divisionsPerRotation ||
        oldDelegate.state.divisionScheme.majorInterval !=
            state.divisionScheme.majorInterval ||
        oldDelegate.state.divisionScheme.secondaryMajorInterval !=
            state.divisionScheme.secondaryMajorInterval ||
        oldDelegate.theme != theme;
  }
}
