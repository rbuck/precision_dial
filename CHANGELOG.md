# Changelog

## 0.3.0

- Add opt-in `ThrottledDialHaptics`, a composable, monotonic-clock feedback
  dispatcher with a configurable global interval and longer minor interval.
  Excess feedback requests are dropped, not queued; existing tracking,
  acceleration, rendering, and default cadence remain unchanged.
- Extend the acceleration laboratory with unrestricted and rate-limited haptic
  profiles, optional priority for higher divisions, and dispatch counters.
- Handle missing and failing platform haptic implementations as best-effort
  feedback without leaking platform exceptions into rotary interaction.
- Add deterministic cadence tests, integrated tracking regressions, and tests
  for invalid timing supplied by a custom acceleration policy.
- Document architecture, module boundaries, invariants, lifecycle, extension
  contracts, and intentionally deferred design decisions.
- Keep secondary-major configuration valid when the generic example changes
  its major interval, including while secondary-major divisions are disabled.
- Correct root ignore patterns for generated runners under `example/`.

## 0.2.0

- Add optional velocity-sensitive detent scaling with injectable policies,
  integer multipliers, configurable threshold hysteresis, smoothing, and
  inactivity resets.
- Separate accepted physical rotation and haptic detents from accelerated
  logical position while preserving existing unaccelerated behavior.
- Keep accelerated travel within inclusive limits, including partial final
  jumps, and restore 1× precision on reversal or a new gesture.
- Add acceleration diagnostics, an interactive tuning example, and
  deterministic policy, timing, and widget regression tests.

## 0.1.0

- Initial standalone package and Android example source.
- Controlled rotary input with cumulative detents.
- Fixed outer scale and rotating inner face.
- Configurable minor, major and secondary-major division hierarchy.
- Injectable haptics, theme and renderer.
