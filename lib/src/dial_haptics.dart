import 'dart:async';

import 'package:flutter/services.dart';

import 'division_scheme.dart';

/// Feedback intensity. Actual sensation depends on the platform and device.
enum DialHapticStrength { off, light, medium, strong }

/// Selects feedback independently for each division level.
class DialHapticsConfiguration {
  /// Defaults to light, medium, and strong feedback, respectively.
  const DialHapticsConfiguration({
    this.enabled = true,
    this.minor = DialHapticStrength.light,
    this.major = DialHapticStrength.medium,
    this.secondaryMajor = DialHapticStrength.strong,
  });

  /// Whether feedback is enabled. Custom implementations must honor this.
  final bool enabled;

  /// Strength for ordinary divisions.
  final DialHapticStrength minor;

  /// Strength for major divisions.
  final DialHapticStrength major;

  /// Strength for secondary-major divisions.
  final DialHapticStrength secondaryMajor;

  /// Returns the selected strength regardless of [enabled].
  DialHapticStrength strengthFor(DialDivisionLevel level) {
    return switch (level) {
      DialDivisionLevel.minor => minor,
      DialDivisionLevel.major => major,
      DialDivisionLevel.secondaryMajor => secondaryMajor,
    };
  }
}

/// Injectable feedback boundary. Implementations should not throw into input
/// handling if a platform does not support haptics.
abstract interface class DialHaptics {
  /// Processes one physical detent with the supplied feedback configuration.
  /// With acceleration enabled, [event] uses cumulative physical coordinates,
  /// not the accelerated logical value.
  void trigger(DialDivisionEvent event, DialHapticsConfiguration configuration);
}

/// Default implementation backed by Flutter's platform haptic APIs.
class FlutterDialHaptics implements DialHaptics {
  /// Creates the stateless platform haptic dispatcher.
  const FlutterDialHaptics();

  @override
  void trigger(
    DialDivisionEvent event,
    DialHapticsConfiguration configuration,
  ) {
    if (!configuration.enabled) return;
    final strength = configuration.strengthFor(event.level);
    switch (strength) {
      case DialHapticStrength.off:
        return;
      case DialHapticStrength.light:
        unawaited(_ignorePlatformFailure(HapticFeedback.selectionClick()));
      case DialHapticStrength.medium:
        unawaited(_ignorePlatformFailure(HapticFeedback.mediumImpact()));
      case DialHapticStrength.strong:
        unawaited(_ignorePlatformFailure(HapticFeedback.heavyImpact()));
    }
  }

  // Feedback is best-effort. A missing or unsupported platform implementation
  // must not leak an unhandled asynchronous error into rotary interaction.
  Future<void> _ignorePlatformFailure(Future<void> feedback) async {
    try {
      await feedback;
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
