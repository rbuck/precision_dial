import 'package:material_ui/material_ui.dart';

/// Visual parameters supplied to a renderer.
///
/// The default Canvas renderer uses the colors and ring widths. Its tick
/// lengths are fixed; the tick-length fields are available to custom renderers.
///
/// This is deliberately independent of application ThemeData. Applications
/// may derive these values from their own theme or supply a complete renderer.
@immutable
class PrecisionDialTheme {
  /// Creates a visual theme with the default graphite finish.
  const PrecisionDialTheme({
    this.backgroundColor = const Color(0xFF171B19),
    this.outerTrackColor = const Color(0xFF303633),
    this.outerTickColor = const Color(0xFF858D87),
    this.majorTickColor = const Color(0xFFE49A58),
    this.innerDiscColor = const Color(0xFF292F2B),
    this.innerRimColor = const Color(0xFF454D47),
    this.innerTickColor = const Color(0xFF171C19),
    this.indexColor = const Color(0xFFE49A58),
    this.recessHighlightColor = const Color(0x337F8981),
    this.outerRingWidth = 0.045,
    this.innerRimWidth = 0.035,
    this.minorTickLength = 0.035,
    this.majorTickLength = 0.075,
    this.secondaryTickLength = 0.095,
  });

  /// Background surface color.
  final Color backgroundColor;

  /// Fixed outer ring stroke color.
  final Color outerTrackColor;

  /// Minor outer graduation color.
  final Color outerTickColor;

  /// Major and secondary-major outer graduation color.
  final Color majorTickColor;

  /// Base color of the rotating inner disc.
  final Color innerDiscColor;

  /// Color of the inner rim and outer disc gradient.
  final Color innerRimColor;

  /// Rotating inner graduation color.
  final Color innerTickColor;

  /// Fixed index marker color.
  final Color indexColor;

  /// Highlight color in the shallow center recess.
  final Color recessHighlightColor;

  /// Widths and lengths are fractions of the dial diameter.
  final double outerRingWidth;

  /// Inner rim width as a fraction of the dial diameter.
  final double innerRimWidth;

  /// Minor tick length for custom renderers, as a diameter fraction.
  /// The default renderer currently uses a fixed length.
  final double minorTickLength;

  /// Major tick length for custom renderers, as a diameter fraction.
  /// The default renderer currently uses a fixed length.
  final double majorTickLength;

  /// Secondary-major tick length for custom renderers, as a diameter fraction.
  /// The default renderer currently uses a fixed length.
  final double secondaryTickLength;

  /// Returns a new theme, retaining every unspecified parameter.
  PrecisionDialTheme copyWith({
    Color? backgroundColor,
    Color? outerTrackColor,
    Color? outerTickColor,
    Color? majorTickColor,
    Color? innerDiscColor,
    Color? innerRimColor,
    Color? innerTickColor,
    Color? indexColor,
    Color? recessHighlightColor,
    double? outerRingWidth,
    double? innerRimWidth,
    double? minorTickLength,
    double? majorTickLength,
    double? secondaryTickLength,
  }) {
    return PrecisionDialTheme(
      backgroundColor: backgroundColor ?? this.backgroundColor,
      outerTrackColor: outerTrackColor ?? this.outerTrackColor,
      outerTickColor: outerTickColor ?? this.outerTickColor,
      majorTickColor: majorTickColor ?? this.majorTickColor,
      innerDiscColor: innerDiscColor ?? this.innerDiscColor,
      innerRimColor: innerRimColor ?? this.innerRimColor,
      innerTickColor: innerTickColor ?? this.innerTickColor,
      indexColor: indexColor ?? this.indexColor,
      recessHighlightColor: recessHighlightColor ?? this.recessHighlightColor,
      outerRingWidth: outerRingWidth ?? this.outerRingWidth,
      innerRimWidth: innerRimWidth ?? this.innerRimWidth,
      minorTickLength: minorTickLength ?? this.minorTickLength,
      majorTickLength: majorTickLength ?? this.majorTickLength,
      secondaryTickLength: secondaryTickLength ?? this.secondaryTickLength,
    );
  }
}
