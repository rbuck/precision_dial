# Generic Precision Dial

An interactive laboratory for exploring the public `PrecisionDial` API without
assuming any particular application unit.

## Features

- Displays the signed cumulative detent count and provides a reset action.
- Adjusts the number of detents per revolution, major interval, and optional
  secondary-major interval.
- Enables or disables platform haptics and selects minor, major, and
  secondary-major feedback strengths independently.
- Switches between graphite, aluminium, and bronze themes.
- Demonstrates an application-owned `AccentOverlayRenderer` that delegates
  drawing to `CanvasPrecisionDialRenderer` and adds a decorative center ring.
- Enables or disables dial input and displays the latest 12 division events
  with the crossed detent, classification, and direction.

The reset action supplies a new controlled value without producing a rotary
event. The dial otherwise allows unbounded signed travel. For a real
instrument, configure travel limits as appropriate.

## Running the example

From this directory, generate the Android runner if necessary:

```bash
flutter create --platforms android --project-name precision_dial_example .
flutter pub get
flutter run
```

The local `precision_dial` dependency is `path: ../../`. Preserve the dependency
and existing application source when generating the runner.

Alternatively, from the repository root:

```bash
make run-generic
```

## Testing

From this directory:

```bash
flutter pub get
flutter test
flutter analyze
```

The widget test checks the default showcase configuration, the controlled
value readout, and resetting the dial. For tactile feedback and the interactive
material presets, also run the example on a physical Android device.

See the [package README](../../README.md) for the public API and renderer
contract.
