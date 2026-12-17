# Acceleration Laboratory

This example demonstrates optional velocity-sensitive detent scaling.
Turn the dial slowly for precise adjustment, then spin it faster for larger
logical jumps without increasing the rendered wheel's rotation rate.

## Default profile

The dial has 50 physical detents per revolution and an optional inclusive
logical range of 0–500. Angular velocity is in gradians per second
(400 grad per revolution).

| Tier | Enter | Exit | Logical gain |
| --- | ---: | ---: | ---: |
| Precision | — | — | 1× |
| Moderate | 100 grad/s | 80 grad/s | 2× |
| Fast | 200 grad/s | 160 grad/s | 3× |
| Coarse | 340 grad/s | 280 grad/s | 10× |

The velocity filter uses a 60 ms smoothing time constant and resets after
180 ms of inactivity. The thresholds are starting points for device testing.

## Controls and diagnostics

- **Velocity acceleration:** compare the accelerated dial with ordinary 1×
  input without changing its rendering.
- **Hard stops:** enable/disable the logical range 0–500. Enabling it clamps
  the current value to that range.
- **Velocity threshold scale:** scale all enter and exit thresholds together.
  Lower settings accelerate earlier; higher settings require faster rotation.
- **Coarse gain:** set the multiplier of the fastest tier.
- **Smoothing:** adjust the velocity filter's time constant; zero uses
  instantaneous velocity.
- **Reset position:** reset both logical and physical position to zero.

The primary readout is the controlled logical detent value. The last pointer
sample displays filtered angular velocity, selected multiplier, cumulative
physical detent, and accepted physical steps. At a hard stop, the selected
multiplier need not equal the actual logical jump. The diagnostics describe
pointer updates, not programmatic or accessibility changes.

## Physical testing

1. Rotate slowly and confirm single-detent precision.
2. Accelerate into each tier and observe the gain without extra wheel rotation
   or accelerated haptic pulses.
3. Reverse direction and confirm immediate 1× movement.
4. Pause then resume; the initial movement should use 1×.
5. Spin into a hard stop and verify the dial stops at the exact logical bound.
   Reverse and check that blocked travel has not accumulated.
6. Adjust threshold scale, coarse gain, and smoothing to find a comfortable
   profile for the device. Compare tests with acceleration disabled.

The package has no knowledge of domain units; applications choose the base
increment and acceleration profile independently.

## Running the example

From the repository root:

```bash
make run-acceleration
```

Or from this directory, generate a missing Android runner and run the app:

```bash
flutter create --platforms android --project-name precision_dial_acceleration_example .
flutter pub get
flutter run
```

The example references the local package via `path: ../../`.

## Testing

```bash
flutter pub get
flutter test
flutter analyze
```

The widget test checks the profile, controlled value, diagnostic readout,
and reset action. The package tests cover timestamp-driven velocity,
hysteresis, physical/logical detents, limits, and direction changes.

See the [package README](../../README.md) for the complete API overview.
