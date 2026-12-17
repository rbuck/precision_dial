# Tests

The package uses Flutter's unit and widget test framework.

From the repository root:

```bash
flutter pub get
flutter test
flutter test --coverage
flutter analyze lib test
```

Coverage data is written to `coverage/lcov.info`. To also analyze and test
all demonstration applications, run `make check` and `make test`.

## Coverage by contract

| Test file | Behavior exercised |
| --- | --- |
| `division_scheme_test.dart` | Minor/major/secondary-major classification, negative and zero detents, scheme validation |
| `precision_dial_test.dart` | Construction, semantic actions, bounds, real drag reversal, arbitrary division counts, long-duration integer tracking, circular center-button hit testing |
| `precision_dial_contract_test.dart` | Signed event ordering, fractional rounding and reset, lower/upper/fixed bounds, external updates, division reconfiguration, disabled input, renderer state |
| `dial_haptics_test.dart` | Strength configuration and default platform channel dispatch, including disabled and off settings |
| `detent_acceleration_test.dart` | Tier hysteresis, validation, immutable configuration, velocity smoothing, timestamp faults, inactivity and reversal resets |
| `precision_dial_acceleration_test.dart` | Logical gain, physical rotation and feedback, partial final jumps, fractional accumulation, restoration, unaccelerated and semantic input |
| `precision_dial_theme_test.dart` | Theme copying, supplied overrides, and preservation of unspecified fields |

The tests use injected haptic recorders and mock platform channels, so they
do not require haptic hardware. Tests for precise detent arithmetic drive
the dial's gesture callbacks with deterministic angular samples; separate
pointer tests cover Flutter gesture recognition and the center-button region.

All example applications have their own widget tests under
`example/<name>/test/`. These check the generic showcase's controlled
readout/reset, the grad-based example's signed integer conversion, and the
acceleration laboratory's controlled value and diagnostic display.

Hardware haptic strength, gesture ergonomics, visual quality, and rendering
performance require on-device testing. Run the Android examples for those
checks.
