# Grad-based Precision Dial

This example demonstrates a decimal instrument configuration of
`PrecisionDial` using cumulative gradians (grad, also called gon) and a
millimeter readout. It models rotary input for bellows draw, rather than
calculating exposure compensation.

## Configuration

A revolution is 400 grad and a right angle is 100 grad. The example uses
50 detents per revolution, so each detent represents exactly eight grad.

| Parameter | Value |
| --- | --- |
| Detents per revolution | 50 |
| Gradians per detent | 8 |
| Millimeters per detent | 1 |
| Millimeters per revolution | 50 |
| Major division interval | 10 detents (10 mm, 80 grad) |
| Secondary-major interval | Not configured |

A major division occurs at every multiple of ten, including zero and negative
multiples. Minor and major haptics use the package defaults (light and medium,
respectively).

## Value and angular conversion

The parent widget stores a signed integer draw value, which is also the
cumulative detent count. The corresponding cumulative angular value is an
exact integer multiplication:

```dart
static const int gradPerDetent = 8;
static const int divisionsPerRotation = 50;

int _drawMm = 0;

int get _grad => _drawMm * gradPerDetent;
```

The dial is configured as follows:

```dart
PrecisionDial(
  value: _drawMm,
  onChanged: (value) {
    setState(() => _drawMm = value);
  },
  divisionsPerRotation: divisionsPerRotation,
  divisionScheme: const DivisionScheme(majorInterval: 10),
  semanticLabel: 'Bellows draw',
)
```

| Cumulative detents | Draw | Cumulative angle |
| ---: | ---: | ---: |
| -1 | -1 mm | -8 grad |
| 0 | 0 mm | 0 grad |
| 1 | 1 mm | 8 grad |
| 10 | 10 mm | 80 grad |
| 50 | 50 mm | 400 grad |
| 51 | 51 mm | 408 grad |

The numeric readouts do not wrap at a revolution. Only the visual dial angle
wraps. Clockwise rotation increases both numeric values; counterclockwise
rotation decreases them.

The package is not restricted to gradians or decimal instruments. Touch
angles are measured and quantized internally, while the application's
detent-to-unit conversion uses integer arithmetic. The widget retains
fractional detent travel between updates within a gesture.

The example intentionally leaves both travel directions unbounded, including
negative draw values. A real bellows instrument should configure suitable
`minValue` and `maxValue` limits and own any exposure calculations or
persistence.

## Running the example

From this directory, generate the Android runner if it does not exist:

```bash
flutter create --platforms android --project-name precision_dial_grad_example .
flutter pub get
flutter run
```

The example's `pubspec.yaml` already references the local package via
`path: ../..`. Preserve that dependency and the existing example source
when generating the runner.

Alternatively, from the repository root:

```bash
make run-grad_based
```

## Testing

From this directory:

```bash
flutter pub get
flutter test
flutter analyze
```

The widget tests exercise initial rendering and the signed millimeter/gradian
mapping when the parent accepts a changed detent value. The package's own
tests cover rotary gesture tracking and bounds.

See the [package README](../../README.md) for the full API overview.
