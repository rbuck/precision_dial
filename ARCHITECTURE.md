# Precision Dial Architecture

## Scope and design goals

Precision Dial is a controlled Flutter rotary input widget for instrument
interfaces. Its responsibility is to translate physical interaction into
signed integer detents and to present the resulting position. Application
units, measurement calculations, persisted settings, and surrounding layouts
belong to the consuming application.

The governing design goals are:

- Preserve exact integer detent arithmetic after angular sampling.
- Keep controlled logical position and accepted physical rotation distinct
  when acceleration is enabled.
- Enforce inclusive input limits without storing blocked travel.
- Keep rendering, gain selection, and haptic dispatch replaceable without
  modifying the input algorithm.
- Make new behavior optional, with stable unaccelerated and unrestricted
  feedback defaults.
- Do not introduce native code, dependencies, background timers, or queued
  effects just to support an optional input policy.

## Public surface and modules

Applications import `package:precision_dial/precision_dial.dart`. Internal
implementation paths are not supported application interfaces.

| Module | Responsibility |
| --- | --- |
| `precision_dial.dart` (entry point) | Exports the supported public surface |
| `src/precision_dial.dart` | Controlled widget, Flutter gestures, semantic actions, state reconciliation, detent accumulation, limits, event dispatch |
| `src/angular_velocity_tracker.dart` | Internal per-gesture velocity estimator and reset behavior |
| `src/detent_acceleration.dart` | Immutable motion and diagnostic data, stateless gain policy, threshold implementation |
| `src/division_scheme.dart` | Cumulative detent classification and crossing events |
| `src/dial_haptics.dart` | Feedback strengths, interface, Flutter platform implementation |
| `src/throttled_dial_haptics.dart` | Optional feedback decorator and per-instance monotonic cooldown |
| `src/precision_dial_renderer.dart` | Immutable render state and rendering extension contract |
| `src/precision_dial_theme.dart` | Visual parameters; no interaction state |
| `src/rendering/default_precision_dial_renderer.dart` | Default Canvas appearance |

### Dependencies

Arrows represent calls or data flow, not separate processes. The application
assembles the policies and owns the controlled value.

```text
                           Application
                 policies / value | ^ onChanged
                                  v |
Flutter pointer / semantics --> PrecisionDial
                                  |
               +------------------+--------------------+
               |                  |                    |
          velocity tracker    division scheme      render state
               |                  |                    |
          acceleration      logical events        renderer + theme
             policy          physical events          |
                                  |                 Canvas or
                                  v                 custom renderer
                             DialHaptics
                                  |
                         optional throttle
                                  |
                        default/custom delegate
                                  |
                         Flutter platform APIs
```

The velocity tracker depends on acceleration policy types, not rendering or
feedback. The division scheme has no dependencies on Flutter, acceleration,
or rendering. The haptic decorator knows only `DialHaptics`, detent events,
feedback configuration, and elapsed time. It has no knowledge of the
acceleration multiplier or the controlled value.

The default renderer consumes render state and theme. It does not receive
the gesture controller and cannot change the rotary position. Alternative
renderers implement the same contract.

## State and coordinate systems

The controlled `value` is a signed cumulative logical detent count. It
does not wrap. The application must supply accepted changes back to the
widget; the widget's transient reported value is not a second application
model.

| State | Owner | Meaning |
| --- | --- | --- |
| `widget.value` | Application | Committed logical value at the widget boundary |
| `_reportedValue` | Widget state | Most recently requested logical position during input |
| `_physicalDetent` | Widget state | Accepted cumulative physical detents with acceleration |
| `_lastAngle` | Widget state | Previous quantized touch angle, or null outside a gesture |
| `_remainder` | Widget state | Unreported fractional detent travel |
| Velocity history and selected gain | Velocity tracker | Per-gesture timing and motion state |
| Cooldown timestamp | Optional throttle | Last forwarded request or defensive clock-rebase anchor |
| `PrecisionDialRenderState` | Renderer input | Immutable snapshot used for drawing |

With acceleration off, physical position equals logical position. With
acceleration on, one accepted physical step can advance the requested
logical value by multiple units; the accepted physical count still moves by
one. The wrapped visual angle is computed from the physical count and
rotation offset. Semantic readouts refer to logical position.

The widget has no intrinsic persistence. Restoring an external logical value
establishes a canonical physical position from that value. Independent
persistence of physical position is deliberately not part of this contract.

## Input pipeline

### Angular sampling and integer detent arithmetic

Touch positions are converted to angles at the input boundary using
`atan2`. The absolute angle is quantized on a fixed grid of
`R = 1,200,000` units per revolution. Successive angles are unwrapped to
their shortest signed difference. Input sampling must be frequent enough
that actual movement between samples is less than half a revolution.

For `D` physical detents per revolution, signed angular displacement
`delta`, and retained integer residual `remainder`:

```text
travel = remainder + delta * D
steps = floor((travel + R/2) / R)
remainder = travel - steps * R
```

Rounding is to the nearest physical detent, with ties toward positive
infinity. The scaled remainder is always in the half-open interval
`[-R/2, R/2)` after rounding. Gesture resets and arrival at an accelerated bound clear
the residual explicitly. Scaling before dividing supports arbitrary practical
positive division counts without requiring that they divide R exactly.

Without acceleration the signed physical steps directly determine the
logical change. With optional gain `k`, the requested change is
`steps * k` before clamping. The multiplier applies to accepted physical
steps, not to the incoming fractional angular travel.

### Limits and direction reversal

The lower and upper bounds are independently optional and inclusive.
Equal limits are permitted. The supplied application value must already be
valid for the active limits.

At a hard stop, blocked travel does not accumulate. For accelerated input,
the remaining logical distance is converted to an allowed physical count
using ceiling division by the gain. The final accepted physical detent may
therefore represent a shorter logical jump than the nominal gain. The
requested logical value is clamped exactly to the applicable endpoint.
Arrival at an accelerated hard stop clears residual travel.

Reversing from a hard stop does not unwind blocked angular debt. Normal
sub-detent rounding still applies to actual reverse motion.

### Velocity and gain selection

The velocity estimator uses source pointer timestamps, rather than wall-clock
time. Signed angular displacement is converted to nonnegative angular
speed in gradians per second (400 grad per revolution). The estimator
retains fractional velocity precision in milligradians per second and
uses elapsed-time-weighted smoothing.

`DetentAcceleration` is a stateless, immutable policy contract. It receives
filtered speed, current direction, and preceding selected gain. It must
return a positive integer multiplier. The tracker, rather than the policy,
owns temporal state and ensures 1x behavior for initial motion, reversal,
invalid timestamps, and inactivity. There is no inertial movement.

`ThresholdAcceleration` validates its immutable tier sequence and timing
configuration at construction. The internal tracker separately validates
timing and returned gain because an application-defined policy can bypass
the built-in constructor. These are intentionally distinct validation
boundaries, with tests for each.

The filtered gain is selected once per pointer sample and applies to the
physical steps emitted by that sample. Threshold transitions and initial
samples can differ slightly between different event sampling frequencies;
steady speed is tested for equivalent gain. No claim is made that an
arbitrary coalesced pointer trace produces identical accelerated movement.

### State lifecycle

| Transition | Effect |
| --- | --- |
| Gesture starts | Establish first angle; reset velocity and fractional remainder |
| Gesture ends or is canceled | Discard transient angle, fractional remainder, and velocity history; keep accepted position |
| Parent accepts reported value | Preserve physical position and motion history |
| Parent supplies a different external value | Reconcile logical position; establish canonical physical position and clear residual/velocity history |
| Division resolution changes | End transient gesture and reestablish canonical position |
| Rotation offset changes | Reset transient gesture; apply new visual offset |
| Bounds change | Reset remainder and velocity history, reconcile supplied value |
| Equivalent acceleration policy rebuilt | Preserve motion history |
| Acceleration policy changes | Reset velocity history; toggling on/off also recanonicalizes physical position and ends transient gesture |
| Semantic increase/decrease | Adjust one logical unit within limits, independent of acceleration |
| Disabled input | Do not accept rotary gestures or semantic steps; optional center tap is also disabled |

The center button is a distinct circular hit region. Touches originating
inside it do not participate in the rotary recognizer.

## Event and feedback contracts

`DialDivisionEvent` represents one classified cumulative crossing. Its
coordinate system depends on the receiver:

- `onDivisionCrossed` receives every accepted **logical** crossing, in order.
- `DialHaptics.trigger` receives one event per accepted **physical** detent,
  classified by cumulative physical position.
- `onChanged` receives one final requested logical value for a pointer
  update that produces a change.
- `onAccelerationSample` reports the outcome of each accelerated pointer
  update, including updates that produce no accepted detents. It does not
  fire for semantic actions or ordinary unaccelerated tracking.

With acceleration disabled, each logical event precedes its matching
haptic dispatch; the final value notification follows all crossings. With
acceleration enabled, all logical crossings associated with each physical
step precede its physical haptic request. A haptic implementation must
not alter values or issue input events.

Rendered tick positions are classified from indices within one revolution,
whereas feedback is classified in cumulative coordinates. For graduations
that repeat in alignment every revolution, use intervals that divide the
configured division count.

### Adaptive haptic cadence

The default `FlutterDialHaptics` performs best-effort platform feedback
using the supplied strength configuration. Missing-plugin and platform
exceptions are handled within that dispatcher; unrelated programming errors
are not silently suppressed.

The optional `ThrottledDialHaptics` is a synchronous decorator, not another
gesture or domain policy. It uses a monotonic stopwatch by default.
Injectable elapsed-time clocks make its behavior deterministic in tests.

For each event:

1. Reject disabled feedback and levels configured as off, without consuming
   cooldown.
2. Choose the minimum interval for the event level. Major and
   secondary-major events use the global interval. Minor events use the
   configured minor interval, which must not be shorter than the global
   interval.
3. If less than the required interval has elapsed since the last forwarded
   request, discard the event. Otherwise, record the dispatch timestamp and
   synchronously forward the original event and configuration.

The first eligible event is forwarded immediately. Equality at the
cooldown boundary permits forwarding. A zero interval allows unrestricted
dispatch for the applicable level. Clock regression is defensively rebased
without forwarding the regressing event.

The longer minor interval provides **opportunistic** preference for higher
divisions. A strict global interval still takes precedence, so a major or
secondary-major event immediately following an accepted minor event may be
discarded. A stronger guarantee would require batch-aware feedback
selection or delayed arbitration, neither of which is introduced here.

There are no delayed jobs, timers, or pending feedback queues. The decorator
never replays dropped events after input stops. It limits request
submission, not physical vibration playback; the platform may still suppress
or combine requested effects.

The cooldown is owned by the decorator instance, not by the widget or
acceleration tracker. Applications retain one instance per dial across
ordinary rebuilds. Sharing an instance across dials deliberately shares
the cadence. New instances begin with no cooldown. The decorator does not
need disposal because its stopwatch and transient fields have no scheduled
work or external resources.

## Rendering contract

The renderer receives immutable logical and physical coordinates, wrapped
rotation, enabled state, division configuration, and a visual theme. It
must not own a gesture recognizer or independently mutate the position.

The Canvas renderer preserves the fixed outer scale and rotating inner
disc; repainting depends on relevant render state and theme. Tick lengths
in the current Canvas renderer are fixed; the public theme lengths remain
available to alternative renderers. The package does not modify any
application-specific layout or artwork.

## Verification strategy

The package tests cover:

- Division hierarchy, validation, and signed cumulative events.
- Detent rounding, remainder preservation, gesture reset, hard stops, and
  controlled-value restoration.
- Logical/physical independence, velocity hysteresis, invalid timestamps,
  invalid custom policy timing, and reversal.
- Feedback eligibility, minimum intervals, cooldown priority, no replay,
  platform dispatch errors, per-instance state, and sustained burst behavior.
- Independence of cadence from accelerated and unaccelerated logical
  crossings, physical rotation, and boundaries.
- Semantic actions, center button hit testing, and injected renderers.
- Each example's configuration and controlled-value behavior.

See [test/README.md](test/README.md) for test locations and execution
commands. The CI workflow discovers each example under `example/` and
runs formatting, analysis, and tests.

Physical feedback, interaction comfort, and rendering quality require
device testing. The acceleration laboratory records eligible and forwarded
haptic requests, not hardware-confirmed vibrations. On-device measurements
are necessary before choosing a universally useful cadence profile.

### Performance checks

The primary concerns are input sample cost, logical callback fan-out at high
gain, platform feedback dispatch rate, and rendering cost as the division
count increases. The current haptic decorator stores one timestamp and
performs constant work per request; it does not allocate a pending event
queue. Logical event fan-out is proportional to accepted logical crossings
when a listener is installed. The default Canvas renderer draws a number of
graduations proportional to the configured physical detent count.

Tests include long-duration integer tracking, a sustained accelerated
sample stream with exactly checked logical/physical counts, and a
20,000-request synthetic haptic burst with a bounded forwarded count.
These are deterministic stress/regression tests, not elapsed-time
benchmarks, and do not establish device frame rates.

Profile actual rotary interaction on a representative phone before making
performance changes. See [test/README.md](test/README.md) for the procedure.
Do not gate CI on host-dependent wall-clock timings. Add a reproducible
benchmark if profiling identifies a bottleneck; do not introduce caches,
isolates, or rendering refactors speculatively.

## Review findings and deferred decisions

The current boundaries are suitable for the features implemented through
v0.3.0. The feedback decorator extends the existing interface without
changing the widget's tracking, policy, or rendering algorithms.

| Area | Decision / limitation |
| --- | --- |
| Detent calculation | The unaccelerated and accelerated tracking paths intentionally preserve their respective limit and residual semantics. A shared extraction may reduce duplication, but only after proving equivalence and identifying a concrete maintenance benefit. |
| Feedback priority | Per-event, synchronous dispatch cannot select the highest priority event from an update it has not yet seen. Keep opportunistic preference for now; discuss a batch contract only if physical testing shows it is necessary. |
| Physical position restoration | Canonical restoration is sufficient for existing examples. Discuss independent physical-position persistence only if a consuming application needs it. |
| Canvas tick geometry | Custom-renderer fields exist; the default Canvas geometry is intentionally unchanged. Changing it is a separate visual decision. |
| Valid inputs and numeric limits | Const widget and division constructors use assertions for declared configuration constraints. Applications must supply valid configurations and practical signed integer ranges; no promise is made for arithmetic at platform integer extremes. |
| Rendering performance | No additional caches or renderer split without profiling evidence. |
| Haptic platform capability | The package has no native feedback completion signal. A native implementation or hardware-specific primitives require evidence from physical testing and a separate design review. |

The release fixes previously identified local defects (platform error
handling, the generic example's division reconfiguration, stale runner ignore
patterns, and uncovered custom timing validation) without changing
architectural dependencies.

Future changes should preserve the controlled position contract, avoid changes
to appearance as a side effect of behavior work, include deterministic
regression tests, and document any deliberate divergence from these decisions
before implementation.
