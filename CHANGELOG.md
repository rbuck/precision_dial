# Changelog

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
