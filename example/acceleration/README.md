# Acceleration Laboratory

This example demonstrates optional velocity-sensitive detent scaling and haptic
cadence management.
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
- **Haptic cadence:** choose unrestricted feedback or minimum intervals of
  25, 40, or 60 ms. Unrestricted is the initial setting for comparison.
- **Favor major and secondary-major feedback:** when cadence is limited, use
  twice the selected interval for minor events, leaving more opportunities
  for higher divisions. Turn this off for a uniform interval across levels.
- **Reset position:** reset both logical and physical position to zero and
  restart the haptic counters and cooldown.

The primary readout is the controlled logical detent value. The last pointer
sample displays filtered angular velocity, selected multiplier, cumulative
physical detent, and accepted physical steps. At a hard stop, the selected
multiplier need not equal the actual logical jump. The diagnostics describe
pointer updates, not programmatic or accessibility changes.

Haptic counters show eligible physical feedback requests and requests
forwarded to the platform dispatcher. The difference is the number dropped
by throttling. They do not measure whether the device actually vibrated.
Changing cadence or priority resets the counters and retains the selected
logical dial value. Unlike the acceleration diagnostics, the haptic counters
also include semantic adjustment requests.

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

### Haptic cadence comparison

Keep the preferred acceleration profile fixed (for example 10× coarse gain,
60 or 90 ms smoothing, threshold scale 100%). For each cadence setting:

1. Reset position and counters.
2. Rotate slowly, then spin quickly toward the upper hard stop.
3. Compare whether minor pulses are distinct, major pulses remain perceptible,
   and feedback stops when rotation stops.
4. Reverse at the bound and return to fine motion. Observe whether fine
   feedback resumes as the cooldown expires.
5. Compare requested and forwarded counts. Unrestricted mode should forward
   all eligible requests; throttled mode should forward fewer during rapid
   rotation. A forwarded request does not establish physical playback.

First compare 25, 40, and 60 ms with higher-division preference enabled.
Then compare the best interval with that preference disabled. Repeat with
acceleration disabled to verify cadence is independent of logical gain.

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
reset action, and stable haptic dispatcher configuration across parent
rebuilds. The package tests cover timestamp-driven velocity, hysteresis,
physical/logical detents, limits, direction changes, and cadence.

See the [package README](../../README.md) for the complete API overview.
