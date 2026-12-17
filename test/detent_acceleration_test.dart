import 'package:flutter_test/flutter_test.dart';
import 'package:precision_dial/precision_dial.dart';
import 'package:precision_dial/src/angular_velocity_tracker.dart';

ThresholdAcceleration _policy({int smoothingMs = 0}) => ThresholdAcceleration(
  tiers: const [
    AccelerationTier(enterVelocity: 100, exitVelocity: 80, multiplier: 2),
    AccelerationTier(enterVelocity: 200, exitVelocity: 160, multiplier: 3),
    AccelerationTier(enterVelocity: 340, exitVelocity: 280, multiplier: 10),
  ],
  smoothingWindow: Duration(milliseconds: smoothingMs),
);

int _gain(DetentAcceleration policy, int velocity, int previous) =>
    policy.multiplierFor(
      DetentMotion(
        angularVelocity: velocity,
        direction: 1,
        previousMultiplier: previous,
      ),
    );

class _FixedAcceleration extends DetentAcceleration {
  const _FixedAcceleration(
    this.multiplier, {
    this.smoothingWindow = const Duration(milliseconds: 60),
    this.inactivityTimeout = const Duration(milliseconds: 180),
  });

  @override
  final Duration smoothingWindow;

  @override
  final Duration inactivityTimeout;

  final int multiplier;

  @override
  int multiplierFor(DetentMotion motion) => multiplier;
}

void main() {
  group('ThresholdAcceleration', () {
    test('enters at thresholds and retains gain until exit thresholds', () {
      final policy = _policy();
      expect(_gain(policy, 99, 1), 1);
      expect(_gain(policy, 100, 1), 2);
      expect(_gain(policy, 81, 2), 2);
      expect(_gain(policy, 80, 2), 1);
      expect(_gain(policy, 200, 2), 3);
      expect(_gain(policy, 161, 3), 3);
      expect(_gain(policy, 160, 3), 2);
      expect(_gain(policy, 340, 1), 10);
      expect(_gain(policy, 281, 10), 10);
      expect(_gain(policy, 280, 10), 3);
      expect(_gain(policy, 79, 10), 1);
      expect(_gain(policy, 0, 10), 1);
    });

    test('configuration is immutable and compares by value', () {
      final tiers = _policy().tiers.toList();
      final policy = ThresholdAcceleration(tiers: tiers);
      tiers.clear();
      expect(policy.tiers, hasLength(3));
      expect(() => policy.tiers.clear(), throwsUnsupportedError);
      expect(policy, _policy(smoothingMs: 60));
      expect(policy.hashCode, _policy(smoothingMs: 60).hashCode);
      expect(policy, isNot(_policy()));
    });

    test('rejects unordered tiers and invalid timing', () {
      final tiers = _policy().tiers;
      expect(
        () => ThresholdAcceleration(tiers: tiers.reversed),
        throwsArgumentError,
      );
      expect(
        () => ThresholdAcceleration(tiers: [tiers.first, tiers.first]),
        throwsArgumentError,
      );
      expect(
        () => ThresholdAcceleration(
          tiers: tiers,
          smoothingWindow: const Duration(milliseconds: -1),
        ),
        throwsArgumentError,
      );
      expect(
        () => ThresholdAcceleration(
          tiers: tiers,
          inactivityTimeout: Duration.zero,
        ),
        throwsArgumentError,
      );
    });

    test('empty profile is always 1×', () {
      final policy = ThresholdAcceleration(tiers: const []);
      expect(_gain(policy, 500, 1), 1);
    });
  });

  group('AngularVelocityTracker', () {
    late AngularVelocityTracker tracker;
    late ThresholdAcceleration policy;

    setUp(() {
      tracker = AngularVelocityTracker(unitsPerRotation: 1200000);
      policy = _policy();
      tracker.reset(Duration.zero);
    });

    ({DetentMotion motion, int multiplier}) sample(int delta, int? ms) =>
        tracker.sample(
          delta: delta,
          timestamp: ms == null ? null : Duration(milliseconds: ms),
          policy: policy,
        );

    test('starts at 1×, accelerates, then resets on reversal', () {
      expect(sample(30000, 10).multiplier, 1);
      final fast = sample(30000, 20);
      expect(fast.motion.angularVelocity, 1000);
      expect(fast.multiplier, 10);
      final reverse = sample(-30000, 30);
      expect(reverse.motion.direction, -1);
      expect(reverse.multiplier, 1);
      expect(sample(-30000, 40).multiplier, 10);
    });

    test('pause and stationary samples expire previous gain', () {
      sample(30000, 10);
      expect(sample(30000, 20).multiplier, 10);
      expect(sample(30000, 200).multiplier, 1);
      expect(sample(30000, 210).multiplier, 1);
      expect(sample(30000, 220).multiplier, 10);
      for (var ms = 230; ms <= 400; ms += 10) {
        sample(0, ms);
      }
      expect(sample(30000, 410).multiplier, 1);
    });

    test('invalid or missing timestamps cannot accelerate', () {
      sample(30000, 10);
      expect(sample(30000, 20).multiplier, 10);
      expect(sample(30000, 20).multiplier, 1);
      expect(sample(30000, 19).multiplier, 1);
      expect(sample(30000, null).multiplier, 1);
      expect(sample(30000, 30).multiplier, 1);
      expect(sample(30000, 40).multiplier, 1);
      expect(sample(30000, 50).multiplier, 10);
    });

    test('time-weighted smoothing and reset', () {
      policy = _policy(smoothingMs: 60);
      // 100 grad/s primes the estimator.
      expect(sample(3000, 10).motion.angularVelocity, 100);
      // 600 grad/s for 10 ms smooths to floor((100*60+600*10)/70).
      final filtered = sample(18000, 20);
      expect(filtered.motion.angularVelocity, 171);
      expect(filtered.multiplier, 2);
      tracker.reset(const Duration(milliseconds: 20));
      expect(sample(18000, 30).multiplier, 1);
    });

    test(
      'custom policies are injected and reset rules remain authoritative',
      () {
        const custom = _FixedAcceleration(7);
        expect(
          tracker
              .sample(
                delta: 30000,
                timestamp: const Duration(milliseconds: 10),
                policy: custom,
              )
              .multiplier,
          1,
        );
        expect(
          tracker
              .sample(
                delta: 30000,
                timestamp: const Duration(milliseconds: 20),
                policy: custom,
              )
              .multiplier,
          7,
        );
        expect(
          tracker
              .sample(
                delta: -30000,
                timestamp: const Duration(milliseconds: 30),
                policy: custom,
              )
              .multiplier,
          1,
        );
        expect(
          () => tracker.sample(
            delta: -30000,
            timestamp: const Duration(milliseconds: 40),
            policy: const _FixedAcceleration(0),
          ),
          throwsArgumentError,
        );
      },
    );

    test('tracker rejects invalid timing from a custom policy', () {
      const invalidPolicies = [
        _FixedAcceleration(2, smoothingWindow: Duration(milliseconds: -1)),
        _FixedAcceleration(2, inactivityTimeout: Duration.zero),
        _FixedAcceleration(2, inactivityTimeout: Duration(milliseconds: -1)),
      ];
      for (final custom in invalidPolicies) {
        tracker.reset(Duration.zero);
        expect(
          () => tracker.sample(
            delta: 30000,
            timestamp: const Duration(milliseconds: 10),
            policy: custom,
          ),
          throwsA(
            isA<ArgumentError>().having(
              (error) => error.message,
              'message',
              'Invalid acceleration timing configuration.',
            ),
          ),
        );
      }
    });

    test('steady speed has the same gain at different sample frequencies', () {
      final gains = <int>[];
      for (final interval in [5, 10, 20]) {
        tracker.reset(Duration.zero);
        var result = sample(1500 * interval, interval);
        for (var ms = interval * 2; ms <= 100; ms += interval) {
          result = sample(1500 * interval, ms);
        }
        expect(result.motion.angularVelocity, 500);
        gains.add(result.multiplier);
      }
      expect(gains, [10, 10, 10]);
    });
  });
}
