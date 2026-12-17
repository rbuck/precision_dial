import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:precision_dial/precision_dial.dart';

class _RecordingHaptics implements DialHaptics {
  _RecordingHaptics(this.trace);

  final List<String> trace;
  final events = <DialDivisionEvent>[];

  @override
  void trigger(
    DialDivisionEvent event,
    DialHapticsConfiguration configuration,
  ) {
    events.add(event);
    trace.add('haptic:${event.detent}');
  }
}

class _RecordingRenderer implements PrecisionDialRenderer {
  final states = <PrecisionDialRenderState>[];
  final themes = <PrecisionDialTheme>[];

  @override
  Widget build(
    BuildContext context,
    PrecisionDialRenderState state,
    PrecisionDialTheme theme,
  ) {
    states.add(state);
    themes.add(theme);
    return const SizedBox.expand();
  }
}

class _DialFixture {
  _DialFixture({this.value = 0}) {
    haptics = _RecordingHaptics(trace);
  }

  int value;
  final events = <DialDivisionEvent>[];
  final changes = <int>[];
  final trace = <String>[];
  late final _RecordingHaptics haptics;

  Future<void> mount(
    WidgetTester tester, {
    int divisions = 12,
    int? min,
    int? max,
    double offset = 0,
    bool enabled = true,
    VoidCallback? onCenterPressed,
    PrecisionDialRenderer? renderer,
    PrecisionDialTheme theme = const PrecisionDialTheme(),
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) => PrecisionDial(
              value: value,
              minValue: min,
              maxValue: max,
              divisionsPerRotation: divisions,
              divisionScheme: const DivisionScheme(
                majorInterval: 2,
                secondaryMajorInterval: 4,
              ),
              rotationOffsetTurns: offset,
              enabled: enabled,
              renderer: renderer,
              theme: theme,
              onCenterPressed: onCenterPressed,
              haptics: haptics,
              onDivisionCrossed: (event) {
                events.add(event);
                trace.add('event:${event.detent}');
              },
              onChanged: (next) {
                changes.add(next);
                trace.add('change:$next');
                setState(() => value = next);
              },
            ),
          ),
        ),
      ),
    );
  }
}

GestureDetector _rotaryDetector(WidgetTester tester) {
  return tester.widget<GestureDetector>(
    find
        .descendant(
          of: find.byType(PrecisionDial),
          matching: find.byType(GestureDetector),
        )
        .first,
  );
}

// Exact angular samples in the default 280-pixel dial's local coordinates.
Offset _point(double detents, int divisions) {
  final angle = 2 * math.pi * detents / divisions;
  return const Offset(140, 140) +
      Offset(100 * math.cos(angle), 100 * math.sin(angle));
}

void _start(GestureDetector detector, double detents, int divisions) {
  detector.onPanStart!(
    DragStartDetails(localPosition: _point(detents, divisions)),
  );
}

void _move(GestureDetector detector, double detents, int divisions) {
  final point = _point(detents, divisions);
  detector.onPanUpdate!(
    DragUpdateDetails(globalPosition: point, localPosition: point),
  );
}

void main() {
  testWidgets('multi-detent samples report crossings before final value', (
    tester,
  ) async {
    final fixture = _DialFixture(value: 1);
    await fixture.mount(tester);
    final detector = _rotaryDetector(tester);

    _start(detector, 0, 12);
    _move(detector, 4, 12);
    expect(fixture.value, 5);
    expect(fixture.trace, [
      'event:2',
      'haptic:2',
      'event:3',
      'haptic:3',
      'event:4',
      'haptic:4',
      'event:5',
      'haptic:5',
      'change:5',
    ]);
    expect(fixture.events.map((event) => event.level), [
      DialDivisionLevel.major,
      DialDivisionLevel.minor,
      DialDivisionLevel.secondaryMajor,
      DialDivisionLevel.minor,
    ]);
    expect(fixture.events.every((event) => event.direction == 1), isTrue);

    _move(detector, 0, 12);
    _move(detector, -2, 12);
    expect(fixture.value, -1);
    expect(fixture.changes, [5, 1, -1]);
    expect(fixture.events.skip(4).map((event) => event.detent), [
      4,
      3,
      2,
      1,
      0,
      -1,
    ]);
    expect(
      fixture.events.skip(4).every((event) => event.direction == -1),
      isTrue,
    );
    expect(fixture.haptics.events, fixture.events);
    detector.onPanCancel!();
    await tester.pump();
  });

  testWidgets('fractional travel rounds once and cancel clears residue', (
    tester,
  ) async {
    final fixture = _DialFixture();
    await fixture.mount(tester, divisions: 4);
    final detector = _rotaryDetector(tester);

    _start(detector, 0, 4);
    _move(detector, 0.25, 4);
    expect(fixture.changes, isEmpty);
    _move(detector, 0.5, 4);
    expect(fixture.value, 1); // Positive half-detent tie rounds up.
    _move(detector, 0.75, 4);
    expect(fixture.changes, [1]);
    detector.onPanCancel!();

    _start(detector, 0, 4);
    _move(detector, -0.5, 4);
    expect(fixture.value, 1); // Negative half-detent tie rounds toward +∞.
    _move(detector, -0.75, 4);
    expect(fixture.value, 0);
    detector.onPanCancel!();

    _start(detector, 0, 4);
    _move(detector, 0.25, 4);
    detector.onPanEnd!(DragEndDetails());
    _start(detector, 0, 4);
    _move(detector, 0.25, 4);
    expect(fixture.changes, [1, 0]); // Prior quarter-detent was discarded.
    detector.onPanCancel!();
    await tester.pump();
  });

  for (final direction in [-1, 1]) {
    testWidgets('one-sided bound clamps and reverses ($direction)', (
      tester,
    ) async {
      final fixture = _DialFixture();
      await fixture.mount(
        tester,
        min: direction == -1 ? -2 : null,
        max: direction == 1 ? 2 : null,
      );
      final detector = _rotaryDetector(tester);
      _start(detector, 0, 12);
      _move(detector, direction * 4.0, 12);
      expect(fixture.value, direction * 2);
      final crossingCount = fixture.events.length;

      _move(detector, direction * 5.0, 12);
      expect(fixture.events.length, crossingCount);
      _move(detector, direction * 4.0, 12);
      expect(fixture.value, direction);
      expect(fixture.events.last.direction, -direction);

      _move(detector, 0, 12);
      expect(fixture.value, -direction * 3); // Unbounded opposite side.
      detector.onPanCancel!();
      await tester.pump();
    });
  }

  testWidgets('equal bounds suppress rotary steps in both directions', (
    tester,
  ) async {
    final fixture = _DialFixture(value: 3);
    await fixture.mount(tester, min: 3, max: 3);
    final detector = _rotaryDetector(tester);
    _start(detector, 0, 12);
    _move(detector, 4, 12);
    _move(detector, 0, 12);
    _move(detector, -4, 12);
    detector.onPanCancel!();
    await tester.pump();

    expect(fixture.value, 3);
    expect(fixture.trace, isEmpty);
  });

  testWidgets('programmatic position updates are silent and authoritative', (
    tester,
  ) async {
    final fixture = _DialFixture();
    final renderer = _RecordingRenderer();
    await fixture.mount(tester, renderer: renderer);

    _start(_rotaryDetector(tester), 0, 12);
    _move(_rotaryDetector(tester), 0.4, 12);
    fixture.value = -7;
    await fixture.mount(tester, renderer: renderer);
    expect(fixture.trace, isEmpty);
    expect(renderer.states.last.value, -7);

    final detector = _rotaryDetector(tester);
    _move(detector, 0.6, 12); // Old fractional travel must not survive.
    expect(fixture.value, -7);
    _move(detector, 1.1, 12);
    expect(fixture.changes, [-6]);
    expect(fixture.events.single.detent, -6);
    detector.onPanCancel!();
    await tester.pump();
  });

  testWidgets('changing resolution resets the active gesture', (tester) async {
    final fixture = _DialFixture();
    await fixture.mount(tester);
    _start(_rotaryDetector(tester), 0, 12);
    _move(_rotaryDetector(tester), 0.4, 12);

    await fixture.mount(tester, divisions: 8);
    final detector = _rotaryDetector(tester);
    _move(detector, 1, 8);
    expect(fixture.trace, isEmpty);

    _start(detector, 0, 8);
    _move(detector, 1, 8);
    expect(fixture.changes, [1]);
    detector.onPanCancel!();
    await tester.pump();
  });

  testWidgets('renderer receives wrapped angle, offset, theme, and state', (
    tester,
  ) async {
    final fixture = _DialFixture(value: -3);
    final renderer = _RecordingRenderer();
    const theme = PrecisionDialTheme(outerRingWidth: 0.06);
    await fixture.mount(
      tester,
      renderer: renderer,
      divisions: 12,
      offset: 0.5,
      theme: theme,
    );
    var state = renderer.states.last;
    expect(state.value, -3);
    expect(state.divisionsPerRotation, 12);
    expect(state.divisionScheme.majorInterval, 2);
    expect(state.divisionScheme.secondaryMajorInterval, 4);
    expect(state.rotationRadians, closeTo(math.pi / 2, 1e-10));
    expect(state.enabled, isTrue);
    expect(renderer.themes.last, same(theme));

    await fixture.mount(
      tester,
      renderer: renderer,
      divisions: 12,
      offset: -0.25,
      enabled: false,
      theme: theme,
    );
    state = renderer.states.last;
    expect(state.rotationRadians, closeTo(math.pi, 1e-10));
    expect(state.enabled, isFalse);
    expect(fixture.trace, isEmpty);
  });

  testWidgets('disabled input has no rotary or center-button actions', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      // Existing test body.
    } finally {
      handle.dispose();
    }
    final fixture = _DialFixture();
    var presses = 0;
    await fixture.mount(
      tester,
      enabled: false,
      onCenterPressed: () => presses++,
    );
    final data = tester
        .getSemantics(find.bySemanticsLabel('Rotary dial'))
        .getSemanticsData();
    expect(data.hasAction(SemanticsAction.increase), isFalse);
    expect(data.hasAction(SemanticsAction.decrease), isFalse);
    final button = tester
        .getSemantics(find.bySemanticsLabel('Dial center button'))
        .getSemanticsData();
    expect(button.hasAction(SemanticsAction.tap), isFalse);

    final center = tester.getCenter(find.byType(PrecisionDial));
    await tester.tapAt(center);
    final gesture = await tester.startGesture(center + const Offset(100, 0));
    await gesture.moveTo(center + const Offset(0, 100));
    await gesture.moveTo(center + const Offset(-100, 0));
    await gesture.up();
    await tester.pump();
    expect(presses, 0);
    expect(fixture.trace, isEmpty);
  });
}
