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
| `dial_haptics_test.dart` | Strength configuration, default platform channel dispatch, disabled/off settings, unavailable platform handling |
| `throttled_dial_haptics_test.dart` | Interval validation, injected monotonic timing, global cooldown, higher-division preference, uniform/unrestricted cadence, disabled/off requests, backward clock, per-instance state, no deferred playback |
| `detent_acceleration_test.dart` | Tier hysteresis, validation, immutable configuration, velocity smoothing, timestamp faults, invalid custom policy timing, inactivity and reversal resets |
| `precision_dial_acceleration_test.dart` | Logical gain, physical rotation and feedback, partial final jumps, fractional accumulation, restoration, unaccelerated and semantic input, cadence independence |
| `precision_dial_theme_test.dart` | Theme copying, supplied overrides, and preservation of unspecified fields |

The tests use injected haptic recorders and mock platform channels, so they
do not require haptic hardware. Tests for precise detent arithmetic drive
the dial's gesture callbacks with deterministic angular samples; separate
pointer tests cover Flutter gesture recognition and the center-button region.

All example applications have their own widget tests under
`example/<name>/test/`. These check the generic showcase's controlled
readout/reset and valid division configuration, the grad-based example's
signed integer conversion, and the acceleration laboratory's controlled value,
diagnostic display, and cadence configuration lifecycle.

Hardware haptic strength, gesture ergonomics, visual quality, and rendering
performance require on-device testing. Run the Android examples for those
checks.


The haptic throttle tests use an injected elapsed-time clock, not wall-clock
delays. Tests assert which requests are forwarded; hardware feedback quality
remains an on-device acceptance check. See [ARCHITECTURE.md](../ARCHITECTURE.md)
for the boundary and invariants those tests protect.

## Performance and device profiling

Sustained-input tests drive the accelerated dial through 100 revolutions
(4,000 physical samples) and assert the complete logical event count,
physical position, and limited haptic dispatch count. A separate 20,000
request burst checks that cadence limits forwarding without deferred
playback. These use synthetic timestamps, so their assertions are
independent of machine performance.

For a short on-device performance review, first generate the Android runner
if necessary (`make run-acceleration` from the repository root). Then:

```bash
cd example/acceleration
flutter run --profile
```

Use Flutter DevTools' Performance view to compare slow adjustment and
repeated rapid rotations with acceleration and haptic cadence both enabled
and disabled. Inspect UI/raster frame times against the device's refresh
budget, dropped frames, and any sustained memory growth. At 60 Hz the
nominal frame budget is about 16.7 ms; at 120 Hz it is about 8.3 ms.

The example intentionally refreshes diagnostic text during interaction, so
profile an actual consuming instrument as well if a bottleneck appears.
Rate-limited dispatch counters are not a measurement of actuator playback.
Do not impose wall-clock performance thresholds on the package's CI suite;
introduce a benchmark only if a repeatable device measurement identifies
a regression or optimization opportunity.
