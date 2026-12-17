# Precision Dial

A reusable Flutter widget package for precise rotary input in instrument
interfaces.

`precision_dial` provides configurable detents, integer position tracking,
optional travel limits, haptic feedback, and independently customizable
rendering. It is intended for photographic instruments, measuring equipment,
scientific calculators, and other applications requiring precise rotary input.

The package handles rotary interaction and presentation while leaving the
interpretation of detent values to the application.

## Features

- **Controlled integer position** — signed cumulative detents; the value does
  not wrap when the wheel completes a revolution.
- **Configurable divisions** — arbitrary positive detent counts per revolution,
  with major and optional secondary-major classifications.
- **Precise tracking** — quantized angular samples and integer accumulation of
  fractional detent travel within each gesture.
- **Optional acceleration** — configurable integer gain based on angular
  velocity, with hysteresis and immediate fine control on reversal.
- **Travel limits** — independently optional inclusive lower and upper bounds;
  blocked travel is discarded rather than accumulated at a hard stop.
- **Haptic feedback** — independently configurable feedback strengths and an
  injectable feedback implementation, including optional cadence throttling.
- **Custom rendering** — fixed outer scale, rotating inner disc, configurable
  theme, and an application-defined renderer extension point.
- **Optional center button** — an independent circular tap target.
- **Accessibility** — configurable semantic labels and single-detent
  increment/decrement actions that respect travel limits.
- **Application-independent units** — millimeters, gradians, exposure increments,
  and other domain units remain the responsibility of the application.

## Repository structure

```text
precision_dial/
├── lib/
│   ├── precision_dial.dart
│   └── src/
├── test/
├── example/
│   ├── generic/
│   ├── grad_based/
│   └── acceleration/
├── Makefile
├── pubspec.yaml
├── analysis_options.yaml
├── ARCHITECTURE.md
├── CHANGELOG.md
├── LICENSE
└── README.md
```

The `lib/` directory contains the public package API and implementation.
The `test/` directory contains the package's unit and widget tests.
The `example/` directory contains independent demonstration applications
and their widget tests. Android runner projects are generated locally when
needed.

See [ARCHITECTURE.md](ARCHITECTURE.md) for module boundaries, state invariants,
extension contracts, callback ordering, and the design decisions that guide
future changes.

## Installation

Install the published package with:

```bash
flutter pub add precision_dial
```

Or declare a compatible version in your application's `pubspec.yaml`.
For local development with sibling repositories, use a path dependency:

```yaml
dependencies:
  precision_dial:
    path: ../precision_dial
```

Adjust the path relative to the application's `pubspec.yaml`, then run
`flutter pub get`. The included examples already use the appropriate
`../../` path.

## Basic usage

Import the public API:

```dart
import 'package:precision_dial/precision_dial.dart';
```

Create a controlled dial inside a stateful widget:

```dart
int _position = 0;

// Inside build():
PrecisionDial(
  value: _position,
  onChanged: (value) => setState(() => _position = value),
  divisionsPerRotation: 50,
  divisionScheme: const DivisionScheme(majorInterval: 10),
  minValue: 0,
  maxValue: 500,
  semanticLabel: 'Bellows draw',
)
```

Here each detent can represent one millimeter of bellows extension. The widget
only receives integer detents; the parent owns the value, domain conversion,
validation of programmatic inputs, and persistence.

## Rotary interaction

### Controlled position and travel limits

Clockwise motion increases the cumulative value, and counterclockwise motion
decreases it. A revolution crosses `divisionsPerRotation` detents (60 by
default). Without acceleration, the visual angle is derived from the
supplied value modulo the division count, plus the optional
`rotationOffsetTurns`. With acceleration, it follows accepted physical
detents instead.

| Configuration | Travel |
| --- | --- |
| Neither bound | Unbounded in both directions |
| `minValue` only | Lower-bounded |
| `maxValue` only | Upper-bounded |
| Both bounds | Bounded, including both endpoints |

The supplied value must lie within the configured bounds. Equal bounds are
permitted and fix the rotary position. At a limit, movement farther beyond the
limit generates no additional detents or haptics. Reversing direction does not
need to unwind previously blocked travel.

To restore a saved position or update the value externally, supply the new
`value` on rebuild. Programmatic updates do not themselves report division
events or trigger haptics.

### Angular tracking

The widget converts successive touch positions into absolute angles using
`atan2`, quantizes them to a fixed internal grid of 1,200,000 units per
revolution, and unwraps successive samples across the angular seam. It assumes
each sample-to-sample movement is less than half a revolution.

The scaled angular displacement is accumulated in integer arithmetic;
fractional detent travel is retained across updates in the same gesture.
Position is rounded to the nearest detent (ties toward positive infinity).
Unreported travel is discarded when the gesture ends or is canceled. Drag
recognition itself is handled by Flutter.

The widget does not demand that the number of detents divide the internal
angular resolution exactly. A gradian-based configuration, for example, can
use 50 detents per revolution (eight gradians per detent).

### Velocity-sensitive detent scaling

Acceleration is opt-in. Omit `acceleration` (or set it to null) to retain the
original 1× behavior. A profile selects how many logical detents each
physical detent advances at a given angular speed.

```dart
final acceleration = ThresholdAcceleration(
  tiers: const [
    AccelerationTier(enterVelocity: 100, exitVelocity: 80, multiplier: 2),
    AccelerationTier(enterVelocity: 200, exitVelocity: 160, multiplier: 3),
    AccelerationTier(enterVelocity: 340, exitVelocity: 280, multiplier: 10),
  ],
  smoothingWindow: const Duration(milliseconds: 60),
  inactivityTimeout: const Duration(milliseconds: 180),
);
```

Pass the profile to `PrecisionDial(acceleration: acceleration, ...)`.
These velocities are in gradians per second (400 grad = one revolution),
independent of the configured division count. The thresholds and gains are
illustrative settings for tuning on a device, not universal defaults.

| Enter velocity | Exit velocity | Gain |
| ---: | ---: | ---: |
| Below 100 grad/s from rest | — | 1× |
| 100 grad/s | 80 grad/s | 2× |
| 200 grad/s | 160 grad/s | 3× |
| 340 grad/s | 280 grad/s | 10× |

Entry occurs at or above the enter velocity; an active tier is retained
until speed falls to or below its exit velocity. The thresholds and
multipliers must increase strictly. An empty profile selects 1×. The
profile is immutable and compares by value so an equivalent profile may be
recreated by a controlled parent without resetting motion history.

The widget estimates angular velocity from monotonic source pointer timestamps
with integer arithmetic and time-weighted smoothing. Fractional angular
travel is accumulated and rounded on the physical detent grid before applying
gain. The current sample's multiplier applies to physical detents emitted by
that sample; already-emitted detents are never rescaled.

The first movement, a reversal, a new gesture, missing/nonmonotonic timing,
and a pause of at least the inactivity timeout start at 1×. Semantic
increase/decrease actions always move exactly one logical detent. There is
no inertial spinning after release. A hard stop discards blocked travel and
a last accelerated detent may advance by fewer than the selected multiplier
to reach the bound exactly.

Logical and physical positions are independent while acceleration is enabled.
The physical wheel and haptic feedback move at the accepted physical detent
rate; the parent-controlled value changes at the logical rate. The physical
position persists across gestures while the same widget state exists.
Restoring a new external value, changing division resolution, or toggling
acceleration on/off establishes a canonical angle from the supplied logical
value. Physical position is not persisted independently by the package.

Implement or extend `DetentAcceleration` for a custom stateless positive
integer gain policy. Its `multiplierFor` method receives a `DetentMotion`
with filtered angular speed, direction, and the preceding multiplier. The
dial controls timing, direction resets, arithmetic, and limits independently
of the policy.

For tuning, supply `onAccelerationSample` to receive a diagnostic snapshot
after each accelerated pointer update, including speed, selected gain,
accepted physical steps, physical position, and requested logical value.
This callback is not invoked for semantic actions or ordinary unaccelerated
tracking.

See the [acceleration laboratory](example/acceleration/README.md) for an
interactive example.

### Optional center button

Supply `onCenterPressed` to enable the circular center tap target. Configure
its diameter relative to the dial with `centerButtonDiameterFraction`
(default 0.45, strictly between zero and one). Its accessible name is set
through `centerButtonSemanticLabel`.

Touches beginning inside the circle do not become rotary gestures even if
they move beyond it. The callback owns any center-button-specific feedback.

`enabled: false` disables rotary input, accessibility adjustment, and center
button taps.

## Divisions and haptics

A division scheme classifies cumulative detents:

```dart
const DivisionScheme(
  majorInterval: 5,
  secondaryMajorInterval: 15,
)
```

| Level | Example detents |
| --- | --- |
| Minor | 1, 2, 3, 4, 6 |
| Major | 5, 10, 20 |
| Secondary major | 0, 15, 30 |

Negative detents follow the same interval rules. The secondary-major interval,
if configured, must be a positive multiple of the positive major interval.
Secondary major takes precedence over major; a detent is classified once.

The divisions in the rendered ring are classified from indices within one
revolution, while actual detent events are classified using the cumulative
value. For repeating visual and tactile graduations that always align,
choose intervals that divide the number of detents per revolution.

Each crossed detent produces a `DialDivisionEvent` containing the new detent,
its level, and its signed direction (+1 or -1). A single pointer update can
cross several detents: `onDivisionCrossed` reports every crossed **logical**
detent in order before a single `onChanged` notification with the final
value for that update.

Haptic dispatch receives an event for each accepted **physical** detent,
classified by its cumulative physical position. Without acceleration the
logical and physical events are identical, and each crossing is reported
immediately before its haptic. With acceleration, logical crossings for
one physical step precede its single haptic call; the intervening logical
detents do not produce extra vibration.

```dart
const DialHapticsConfiguration(
  enabled: true,
  minor: DialHapticStrength.light,
  major: DialHapticStrength.medium,
  secondaryMajor: DialHapticStrength.strong,
)
```

The default `FlutterDialHaptics` maps these strengths to selection clicks,
medium impacts, and heavy impacts. `off` disables a level; `enabled: false`
suppresses all default platform feedback. Actual feedback depends on the
device and operating system. Platform and missing-plugin failures are treated
as best-effort feedback by the default dispatcher.

Supply a custom `DialHaptics` implementation to record or route feedback
events. It receives the configuration even when feedback is disabled and is
responsible for respecting that configuration and handling platform errors.

### Optional haptic cadence management

Rapid physical rotation may request more feedback pulses than a device can
reproduce distinctly. Wrap the existing dispatcher with
`ThrottledDialHaptics` to bound the dispatch cadence without changing input
or visual behavior:

```dart
// Retain one dispatcher in the application's State, not inside build().
final dialHaptics = ThrottledDialHaptics(
  delegate: const FlutterDialHaptics(),
  minimumInterval: const Duration(milliseconds: 40),
  minimumMinorInterval: const Duration(milliseconds: 80),
);
```

Provide this instance as `PrecisionDial(haptics: dialHaptics, ...)`.
The wrapper is optional; omitting it preserves unrestricted platform
dispatch.

- `minimumInterval` is the minimum time between all accepted haptic
  requests, including major and secondary-major events.
- `minimumMinorInterval` is the time since the last forwarded request
  required to forward a minor event. It defaults to twice the general
  interval; set it equal to the general interval for uniform throttling.
- Requests received during their cooldown are discarded synchronously,
  not queued, delayed, or replayed. The next eligible request after a
  pause is forwarded immediately.
- Disabled or off feedback is not forwarded and consumes no cooldown.
- Major and secondary-major events have more opportunities to pass the
  gate, not guaranteed priority: an event arriving within the global
  cooldown is still discarded.

Both intervals must be nonnegative, and the minor interval must be at least
the general interval. Zero for both is an unrestricted cadence. The clock
defaults to monotonic elapsed time from a stopwatch; tests can inject a
clock for deterministic results.

The wrapper is stateful. Reuse one instance for a dial across controlled
value rebuilds so it retains its last forwarded timestamp. Sharing a
dispatcher across dials intentionally shares the cadence. Changing the
cadence configuration may be done by creating a new instance.

Throttling is independent of the acceleration profile, logical event
callbacks, and rendering. It can also be used with a custom `DialHaptics`
delegate. It measures submitted feedback requests rather than physical
vibration completion, which is not confirmed by the Flutter haptic API.

The [acceleration laboratory](example/acceleration/README.md) compares
unrestricted dispatch with 25, 40, and 60 ms intervals, optionally favoring
higher divisions.

## Appearance and rendering

The default Canvas renderer draws a fixed outer graduation ring and rotating
inner disc with a subdued graphite finish. It does not require image or shader
assets. The center is intentionally free of numeric readouts.

### Theme

Pass a `PrecisionDialTheme` to change the colors and ring widths. For example:

```dart
final theme = const PrecisionDialTheme().copyWith(
  outerRingWidth: 0.05,
  innerRimWidth: 0.04,
);
```

Ring widths are fractions of the dial diameter. The theme is independent of
the application theme. The existing tick-length fields are available to
custom renderers; the default Canvas renderer currently uses fixed tick-length
values.

### Custom renderers

Implement `PrecisionDialRenderer` and supply it to `PrecisionDial.renderer`.
Its `build` method receives an immutable `PrecisionDialRenderState` (logical
value, cumulative `physicalDetent`, wrapped physical visual angle in radians,
division count, division scheme, and enabled state) and the theme.

A renderer can delegate to `CanvasPrecisionDialRenderer` and add decoration,
or replace the drawing pipeline with a custom painter, textures, or
application-owned shader assets. It should not implement a second rotary
gesture handler or own the controlled value.

The [generic example](example/generic/README.md) demonstrates renderer
composition.

## Example applications

| Example | Purpose |
| --- | --- |
| [Generic](example/generic/README.md) | Interactive division, haptic, material, renderer, and event showcase |
| [Grad-based](example/grad_based/README.md) | Integer conversion between millimeters, detents, and cumulative gradians |
| [Acceleration](example/acceleration/README.md) | Interactive tuning of acceleration, hard stops, and haptic cadence |

### Running the examples

From the root of the repository:

```bash
make run-generic
make run-grad_based
make run-acceleration
```

These targets generate missing Android runners. To generate all three explicitly:

```bash
make android
```

See the individual example READMEs for equivalent Flutter commands. Connect an
Android device or start an emulator before running the examples.

## Package responsibilities

| Package | Application |
| --- | --- |
| Gesture recognition and detent tracking | Domain units and value conversion |
| Optional inclusive input bounds | Configuration and programmatic validation |
| Angular velocity and optional acceleration | Gain policy and domain-specific units |
| Division events, haptic dispatch, and optional cadence | Feedback preference, custom delegates, and center button actions |
| Semantic rotary adjustment | Application-specific accessibility labels |
| Theme and renderer state | Persistence and application layout |

Do not import implementation files from `lib/src/`; use the public entry
point `package:precision_dial/precision_dial.dart`.

## Development and testing

From the repository root:

```bash
make help
make verify
```

Or run package-level tests and analysis independently:

```bash
flutter pub get
flutter test
flutter analyze lib test
flutter test --coverage
```

The coverage command generates `coverage/lcov.info`. The package test suite
exercises division classification, tracking and limits, semantic actions,
event ordering, center-button isolation, haptic dispatch, theme copying, and
renderer state, timing, accelerated detent scaling, and haptic cadence. See
[test/README.md](test/README.md) for details.

Run example-specific tests from their respective application directories:

```bash
cd example/grad_based
flutter pub get
flutter test
flutter analyze
```

Use a physical Android device to evaluate touch precision, real haptic
behavior, and rendering performance. Widget tests do not establish hardware
feedback quality.

## Dependencies

The package declares Dart SDK `>=3.8.0 <4.0.0`, Flutter `>=3.27.0`, and
`material_ui: ^1.14.0`. Use a stable Flutter SDK compatible with all resolved
dependencies; the declared minimums alone do not guarantee that every
transitive dependency supports those versions.

The runtime uses Flutter and `material_ui`; development dependencies are
`flutter_test` and `flutter_lints`. The example applications declare their
own dependencies.

Inspect or update resolved dependencies within their declared constraints:

```bash
flutter pub outdated
flutter pub upgrade
```

Review dependency changes before committing them.

## Contributing

Bug reports, suggestions, and improvements are welcome.

Please include:

- Flutter and Dart SDK versions.
- Target platform and device.
- A description and steps to reproduce the issue.
- Expected and actual behavior.
- A minimal reproduction, screenshots, or event traces where relevant.

Run the tests and static analysis before submitting changes.

## License

See [LICENSE](LICENSE) for the terms governing use and distribution
of this project.
