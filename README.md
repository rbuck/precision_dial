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
- **Travel limits** — independently optional inclusive lower and upper bounds;
  blocked travel is discarded rather than accumulated at a hard stop.
- **Haptic feedback** — independently configurable feedback strengths and an
  injectable feedback implementation.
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
│   └── grad_based/
├── Makefile
├── pubspec.yaml
├── analysis_options.yaml
├── CHANGELOG.md
├── LICENSE
└── README.md
```

The `lib/` directory contains the public package API and implementation.
The `test/` directory contains the package's unit and widget tests.
The `example/` directory contains independent demonstration applications
and their widget tests. Android runner projects are generated locally when
needed.

## Installation

The current package is configured for local development (`publish_to: none`).
For an application in a sibling directory, add a local path dependency:

```yaml
dependencies:
  precision_dial:
    path: ../precision_dial
```

Adjust the path relative to the application's `pubspec.yaml`, then run
`flutter pub get`. Both included examples already use the appropriate
`../../` path.

After the package is published to pub.dev, applications can use a normal
versioned dependency instead. No public package availability is assumed here.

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
default). The visual angle is derived from the supplied value modulo the
division count, plus the optional `rotationOffsetTurns`.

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

There is no velocity-dependent acceleration or inertial spinning in the
current implementation.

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
cross several detents: `onDivisionCrossed` and the configured haptics receive
each event in traversal order, before a single `onChanged` notification with
the final value for that update.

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
device and operating system.

Supply a custom `DialHaptics` implementation to record or route feedback
events. It receives the configuration even when feedback is disabled and is
responsible for respecting that configuration and handling platform errors.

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
Its `build` method receives an immutable `PrecisionDialRenderState` (value,
wrapped visual angle in radians, division count, division scheme, and enabled
state) and the theme.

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

### Running the examples

From the root of the repository:

```bash
make run-generic
make run-grad_based
```

These targets generate missing Android runners. To generate both explicitly:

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
| Division events and default haptics | Custom feedback and center button actions |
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
renderer state. See [test/README.md](test/README.md) for details.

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
