/// The strength/category of a crossed division.
enum DialDivisionLevel { minor, major, secondaryMajor }

/// Classifies cumulative detents into a hierarchy of divisions.
///
/// Intervals are measured in minor divisions. A secondary-major interval, when
/// supplied, must be a multiple of [majorInterval].
class DivisionScheme {
  /// Creates a hierarchy of positive cumulative detent intervals.
  const DivisionScheme({this.majorInterval = 5, this.secondaryMajorInterval})
    : assert(majorInterval > 0),
      assert(secondaryMajorInterval == null || secondaryMajorInterval > 0),
      assert(
        secondaryMajorInterval == null ||
            secondaryMajorInterval % majorInterval == 0,
      );

  /// Number of detents between major divisions.
  final int majorInterval;

  /// Optional interval between secondary-major divisions.
  final int? secondaryMajorInterval;

  /// Classifies a signed detent, including zero, with secondary precedence.
  DialDivisionLevel classify(int cumulativeDetent) {
    final secondary = secondaryMajorInterval;
    if (secondary != null && cumulativeDetent % secondary == 0) {
      return DialDivisionLevel.secondaryMajor;
    }
    if (cumulativeDetent % majorInterval == 0) {
      return DialDivisionLevel.major;
    }
    return DialDivisionLevel.minor;
  }
}

/// An individual detent crossing, in cumulative coordinates.
class DialDivisionEvent {
  /// Describes a single crossed detent.
  const DialDivisionEvent({
    required this.detent,
    required this.level,
    required this.direction,
  });

  /// Cumulative position reached by crossing this detent.
  final int detent;

  /// The division classification at [detent].
  final DialDivisionLevel level;

  /// `1` for clockwise/increasing, `-1` for counter-clockwise/decreasing.
  final int direction;
}
