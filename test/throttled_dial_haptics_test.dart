import 'package:flutter_test/flutter_test.dart';
import 'package:precision_dial/precision_dial.dart';

class _RecordingHaptics implements DialHaptics {
  final events = <DialDivisionEvent>[];
  final configurations = <DialHapticsConfiguration>[];

  @override
  void trigger(
    DialDivisionEvent event,
    DialHapticsConfiguration configuration,
  ) {
    events.add(event);
    configurations.add(configuration);
  }
}

class _Clock {
  Duration now = Duration.zero;

  Duration read() => now;

  void at(int milliseconds) => now = Duration(milliseconds: milliseconds);
}

const _configuration = DialHapticsConfiguration();

DialDivisionEvent _event(
  int detent, [
  DialDivisionLevel level = DialDivisionLevel.minor,
]) => DialDivisionEvent(detent: detent, level: level, direction: 1);

void main() {
  late _Clock clock;
  late _RecordingHaptics delegate;

  setUp(() {
    clock = _Clock();
    delegate = _RecordingHaptics();
  });

  ThrottledDialHaptics throttled({int interval = 40, int? minorInterval}) =>
      ThrottledDialHaptics(
        delegate: delegate,
        minimumInterval: Duration(milliseconds: interval),
        minimumMinorInterval: minorInterval == null
            ? null
            : Duration(milliseconds: minorInterval),
        clock: clock.read,
      );

  test('validates intervals and defaults to a longer minor cooldown', () {
    final haptics = throttled();
    expect(haptics.minimumInterval, const Duration(milliseconds: 40));
    expect(haptics.minimumMinorInterval, const Duration(milliseconds: 80));
    expect(() => throttled(interval: -1), throwsArgumentError);
    expect(() => throttled(minorInterval: 20), throwsArgumentError);
    expect(() => throttled(interval: 0), returnsNormally);
  });

  test('slow detents forward unchanged, with the original configuration', () {
    final haptics = throttled();
    final events = [
      _event(1),
      _event(5, DialDivisionLevel.major),
      _event(10, DialDivisionLevel.secondaryMajor),
      _event(11),
    ];
    for (var i = 0; i < events.length; i++) {
      clock.at(i * 100);
      haptics.trigger(events[i], _configuration);
    }

    expect(delegate.events, events);
    expect(delegate.configurations, List.filled(4, _configuration));
  });

  test(
    'global minimum is strict for all levels, including the same sample',
    () {
      final haptics = throttled();
      haptics.trigger(_event(1), _configuration);
      haptics.trigger(_event(5, DialDivisionLevel.major), _configuration);
      clock.at(39);
      haptics.trigger(
        _event(10, DialDivisionLevel.secondaryMajor),
        _configuration,
      );
      clock.at(40);
      haptics.trigger(_event(15, DialDivisionLevel.major), _configuration);
      clock.at(79);
      haptics.trigger(
        _event(20, DialDivisionLevel.secondaryMajor),
        _configuration,
      );
      clock.at(80);
      haptics.trigger(
        _event(30, DialDivisionLevel.secondaryMajor),
        _configuration,
      );

      expect(delegate.events.map((event) => event.detent), [1, 15, 30]);
    },
  );

  test('longer minor interval favors major and secondary-major events', () {
    final haptics = throttled();
    haptics.trigger(_event(1), _configuration);
    clock.at(40);
    haptics.trigger(_event(2), _configuration); // Minor still cooling down.
    haptics.trigger(_event(5, DialDivisionLevel.major), _configuration);
    clock.at(80);
    haptics.trigger(_event(6), _configuration);
    haptics.trigger(
      _event(10, DialDivisionLevel.secondaryMajor),
      _configuration,
    );
    clock.at(159);
    haptics.trigger(_event(11), _configuration);
    clock.at(160);
    haptics.trigger(_event(12), _configuration);

    expect(delegate.events.map((event) => event.detent), [1, 5, 10, 12]);
  });

  test('uniform and zero-duration policies are supported', () {
    final uniform = throttled(minorInterval: 40);
    uniform.trigger(_event(1), _configuration);
    clock.at(40);
    uniform.trigger(_event(2), _configuration);
    expect(delegate.events.map((event) => event.detent), [1, 2]);

    final unrestricted = throttled(interval: 0);
    unrestricted.trigger(_event(3), _configuration);
    unrestricted.trigger(_event(4), _configuration);
    expect(delegate.events.map((event) => event.detent), [1, 2, 3, 4]);
  });

  test(
    'disabled or off requests do not reach the delegate or spend budget',
    () {
      final haptics = throttled();
      haptics.trigger(
        _event(1),
        const DialHapticsConfiguration(enabled: false),
      );
      haptics.trigger(
        _event(5, DialDivisionLevel.major),
        const DialHapticsConfiguration(major: DialHapticStrength.off),
      );
      haptics.trigger(_event(2), _configuration);

      clock.at(70);
      haptics.trigger(
        _event(3),
        const DialHapticsConfiguration(minor: DialHapticStrength.off),
      );
      clock.at(80);
      haptics.trigger(_event(4), _configuration);
      expect(delegate.events.map((event) => event.detent), [2, 4]);
    },
  );

  test('reversal remains subject to the same global cooldown', () {
    final haptics = throttled();
    haptics.trigger(_event(1), _configuration);
    const reverse = DialDivisionEvent(
      detent: 0,
      level: DialDivisionLevel.secondaryMajor,
      direction: -1,
    );
    clock.at(10);
    haptics.trigger(reverse, _configuration);
    clock.at(40);
    haptics.trigger(reverse, _configuration);

    expect(delegate.events, hasLength(2));
    expect(delegate.events.last, same(reverse));
  });

  test('backward injected clock rebases without forwarding a burst', () {
    final haptics = throttled();
    clock.at(100);
    haptics.trigger(_event(1), _configuration);
    clock.at(10);
    haptics.trigger(_event(2), _configuration);
    clock.at(89);
    haptics.trigger(_event(3), _configuration);
    clock.at(90);
    haptics.trigger(_event(4), _configuration);

    expect(delegate.events.map((event) => event.detent), [1, 4]);
  });

  test('a fresh instance owns its own cooldown', () {
    final first = throttled();
    final second = throttled();
    first.trigger(_event(1), _configuration);
    second.trigger(_event(2), _configuration);
    first.trigger(_event(3), _configuration);
    expect(delegate.events.map((event) => event.detent), [1, 2]);
  });

  test('default monotonic clock supports a zero-duration cadence', () {
    final haptics = ThrottledDialHaptics(
      delegate: delegate,
      minimumInterval: Duration.zero,
    );
    haptics.trigger(_event(1), _configuration);
    haptics.trigger(_event(2), _configuration);
    expect(delegate.events.map((event) => event.detent), [1, 2]);
    expect(ThrottledDialHaptics().delegate, isA<FlutterDialHaptics>());
  });

  test('sustained burst has a bounded number of forwarded requests', () {
    final haptics = throttled(minorInterval: 40);
    // Simulate 1,000 requests/sec over 20 seconds, without wall-clock waits.
    for (var i = 0; i < 20000; i++) {
      clock.at(i);
      haptics.trigger(_event(i), _configuration);
    }
    expect(delegate.events, hasLength(500));
    expect(delegate.events.first.detent, 0);
    expect(delegate.events.last.detent, 19960);

    clock.at(20000);
    haptics.trigger(_event(20000), _configuration);
    expect(delegate.events, hasLength(501));
    expect(delegate.events.last.detent, 20000);
  });

  testWidgets('suppressed requests never play later after time advances', (
    tester,
  ) async {
    final haptics = throttled();
    haptics.trigger(_event(1), _configuration);
    haptics.trigger(_event(2), _configuration);
    haptics.trigger(_event(3), _configuration);
    clock.at(1000);
    await tester.pump(const Duration(seconds: 1));
    expect(delegate.events.map((event) => event.detent), [1]);

    haptics.trigger(_event(4), _configuration);
    expect(delegate.events.map((event) => event.detent), [1, 4]);
  });
}
