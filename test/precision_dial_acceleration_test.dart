import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:precision_dial/precision_dial.dart';

class _Haptics implements DialHaptics {
  final events = <DialDivisionEvent>[];

  @override
  void trigger(
    DialDivisionEvent event,
    DialHapticsConfiguration configuration,
  ) {
    events.add(event);
  }
}

class _Renderer implements PrecisionDialRenderer {
  late PrecisionDialRenderState state;

  @override
  Widget build(
    BuildContext context,
    PrecisionDialRenderState state,
    PrecisionDialTheme theme,
  ) {
    this.state = state;
    return const SizedBox.expand();
  }
}

ThresholdAcceleration _profile() => ThresholdAcceleration(
  tiers: const [
    AccelerationTier(enterVelocity: 340, exitVelocity: 280, multiplier: 10),
  ],
  smoothingWindow: Duration.zero,
);

class _Fixture {
  int value = 0;
  final haptics = _Haptics();
  final renderer = _Renderer();
  final events = <DialDivisionEvent>[];
  final samples = <DetentAccelerationSample>[];
  final changes = <int>[];

  Future<void> mount(
    WidgetTester tester, {
    int? min,
    int? max,
    bool accelerated = true,
    bool enabled = true,
    DialHaptics? dispatcher,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) => PrecisionDial(
              value: value,
              onChanged: (next) {
                changes.add(next);
                setState(() => value = next);
              },
              divisionsPerRotation: 40,
              minValue: min,
              maxValue: max,
              enabled: enabled,
              divisionScheme: const DivisionScheme(majorInterval: 2),
              // Deliberately new but equal on every parent rebuild.
              acceleration: accelerated ? _profile() : null,
              onDivisionCrossed: events.add,
              onAccelerationSample: samples.add,
              haptics: dispatcher ?? haptics,
              renderer: renderer,
            ),
          ),
        ),
      ),
    );
  }
}

GestureDetector _detector(WidgetTester tester) =>
    tester.widget<GestureDetector>(
      find.descendant(
        of: find.byType(PrecisionDial),
        matching: find.byType(GestureDetector),
      ),
    );

Offset _point(double detents) {
  final angle = detents * 2 * math.pi / 40;
  return const Offset(140, 140) +
      Offset(100 * math.cos(angle), 100 * math.sin(angle));
}

void _start(WidgetTester tester, double detents, int ms) {
  _detector(tester).onPanStart!(
    DragStartDetails(
      localPosition: _point(detents),
      sourceTimeStamp: Duration(milliseconds: ms),
    ),
  );
}

void _move(WidgetTester tester, double detents, int? ms) {
  final point = _point(detents);
  _detector(tester).onPanUpdate!(
    DragUpdateDetails(
      globalPosition: point,
      localPosition: point,
      sourceTimeStamp: ms == null ? null : Duration(milliseconds: ms),
    ),
  );
}

void main() {
  testWidgets('logical gain does not accelerate physical rotation or haptics', (
    tester,
  ) async {
    final fixture = _Fixture();
    await fixture.mount(tester);
    _start(tester, 0, 0);
    _move(tester, 1, 20);
    await tester.pump();
    _move(tester, 2, 40);
    await tester.pump();
    _move(tester, 4, 80);
    await tester.pump();

    expect(fixture.changes, [1, 11, 31]);
    expect(
      fixture.events.map((e) => e.detent),
      List.generate(31, (i) => i + 1),
    );
    expect(fixture.haptics.events.map((e) => e.detent), [1, 2, 3, 4]);
    expect(fixture.haptics.events.map((e) => e.level), [
      DialDivisionLevel.minor,
      DialDivisionLevel.major,
      DialDivisionLevel.minor,
      DialDivisionLevel.major,
    ]);
    expect(fixture.samples.map((s) => s.multiplier), [1, 10, 10]);
    expect(fixture.samples.last.physicalSteps, 2);
    expect(fixture.samples.last.logicalValue, 31);
    expect(fixture.renderer.state.value, 31);
    expect(fixture.renderer.state.physicalDetent, 4);
    expect(fixture.renderer.state.rotationRadians, closeTo(math.pi / 5, 1e-10));

    _move(tester, 3, 100);
    await tester.pump();
    expect(fixture.value, 30);
    expect(fixture.samples.last.multiplier, 1);
    expect(fixture.renderer.state.physicalDetent, 3);
    expect(fixture.haptics.events.last.direction, -1);
    _detector(tester).onPanCancel!();
  });

  for (final accelerated in [false, true]) {
    testWidgets('cadence does not affect detent tracking ($accelerated)', (
      tester,
    ) async {
      final fixture = _Fixture();
      var now = Duration.zero;
      final dispatcher = ThrottledDialHaptics(
        delegate: fixture.haptics,
        clock: () => now,
      );
      await fixture.mount(
        tester,
        accelerated: accelerated,
        max: accelerated ? 23 : 4,
        dispatcher: dispatcher,
      );
      _start(tester, 0, 0);
      now = const Duration(milliseconds: 20);
      _move(tester, 1, 20);
      await tester.pump();
      now = const Duration(milliseconds: 40);
      _move(tester, 2, 40);
      await tester.pump();
      now = const Duration(milliseconds: 80);
      _move(tester, 4, 80);
      await tester.pump();
      final limit = accelerated ? 23 : 4;
      expect(fixture.value, limit);
      expect(fixture.renderer.state.physicalDetent, 4);
      expect(
        fixture.events.map((event) => event.detent),
        List.generate(limit, (i) => i + 1),
      );
      expect(fixture.haptics.events.map((event) => event.detent), [1, 4]);

      // Further motion is blocked; immediate 1× reversal still works even
      // if the next haptic is throttled.
      now = const Duration(milliseconds: 90);
      _move(tester, 5, 90);
      await tester.pump();
      expect(fixture.value, limit);
      now = const Duration(milliseconds: 100);
      _move(tester, 4, 100);
      await tester.pump();
      expect(fixture.value, limit - 1);
      expect(fixture.renderer.state.physicalDetent, 3);
      expect(fixture.haptics.events.map((event) => event.detent), [1, 4]);
      _detector(tester).onPanCancel!();
    });
  }

  testWidgets('sustained accelerated input preserves travel and cadence', (
    tester,
  ) async {
    final fixture = _Fixture();
    var now = Duration.zero;
    final dispatcher = ThrottledDialHaptics(
      delegate: fixture.haptics,
      minimumMinorInterval: const Duration(milliseconds: 40),
      clock: () => now,
    );
    await fixture.mount(tester, dispatcher: dispatcher);
    final detector = _detector(tester);
    _start(tester, 0, 0);

    // 100 revolutions at 40 physical detents per turn, with 2 ms sample
    // spacing (simulated time). No wall-clock performance assertion.
    for (var i = 1; i <= 4000; i++) {
      now = Duration(milliseconds: i * 2);
      final point = _point((i % 40).toDouble());
      detector.onPanUpdate!(
        DragUpdateDetails(
          globalPosition: point,
          localPosition: point,
          sourceTimeStamp: now,
        ),
      );
    }
    await tester.pump();
    expect(fixture.value, 39991);
    expect(fixture.renderer.state.physicalDetent, 4000);
    expect(fixture.events, hasLength(39991));
    expect(fixture.events.first.detent, 1);
    expect(fixture.events.last.detent, 39991);
    expect(fixture.haptics.events, hasLength(200));
    detector.onPanCancel!();
    await tester.pump(const Duration(seconds: 1));
    expect(fixture.haptics.events, hasLength(200));
  });

  for (final direction in [-1, 1]) {
    testWidgets('partial gain clamps exactly and reverses ($direction)', (
      tester,
    ) async {
      final fixture = _Fixture();
      await fixture.mount(
        tester,
        min: direction < 0 ? -4 : null,
        max: direction > 0 ? 4 : null,
      );
      _start(tester, 0, 0);
      _move(tester, direction.toDouble(), 20);
      await tester.pump();
      _move(tester, direction * 4.0, 40);
      await tester.pump();

      expect(fixture.value, direction * 4);
      expect(fixture.samples.last.multiplier, 10);
      expect(fixture.samples.last.physicalSteps, direction);
      expect(fixture.renderer.state.physicalDetent, direction * 2);
      expect(fixture.haptics.events, hasLength(2));
      expect(fixture.events, hasLength(4));

      _move(tester, direction * 6.0, 60);
      await tester.pump();
      expect(fixture.value, direction * 4);
      expect(fixture.samples.last.physicalSteps, 0);
      expect(fixture.haptics.events, hasLength(2));

      _move(tester, direction * 5.0, 80);
      await tester.pump();
      expect(fixture.value, direction * 3);
      expect(fixture.samples.last.multiplier, 1);
      expect(fixture.renderer.state.physicalDetent, direction);
      _detector(tester).onPanCancel!();
    });
  }

  testWidgets('fractional travel is accumulated before gain', (tester) async {
    final fixture = _Fixture();
    await fixture.mount(tester);
    _start(tester, 0, 0);
    _move(tester, 0.2, 5);
    _move(tester, 0.4, 10);
    expect(fixture.changes, isEmpty);
    _move(tester, 0.6, 15);
    await tester.pump();
    expect(fixture.value, 10);
    expect(fixture.renderer.state.physicalDetent, 1);
    expect(fixture.haptics.events, hasLength(1));
    _detector(tester).onPanCancel!();
  });

  testWidgets('pause, new gesture, and external restoration are precise', (
    tester,
  ) async {
    final fixture = _Fixture();
    await fixture.mount(tester);
    _start(tester, 0, 0);
    _move(tester, 1, 20);
    _move(tester, 2, 40);
    await tester.pump();
    expect(fixture.value, 11);
    _move(tester, 3, 300);
    await tester.pump();
    expect(fixture.value, 12);
    _detector(tester).onPanEnd!(DragEndDetails());
    _start(tester, 0, 320);
    _move(tester, 1, 340);
    await tester.pump();
    expect(fixture.value, 13);
    expect(fixture.renderer.state.physicalDetent, 4);
    _detector(tester).onPanCancel!();

    final count = fixture.haptics.events.length;
    fixture.value = 30;
    await fixture.mount(tester);
    expect(fixture.renderer.state.value, 30);
    expect(fixture.renderer.state.physicalDetent, 30);
    expect(fixture.haptics.events, hasLength(count));
  });

  testWidgets('missing timestamps and disabled acceleration preserve 1×', (
    tester,
  ) async {
    final fixture = _Fixture();
    await fixture.mount(tester);
    _start(tester, 0, 0);
    _move(tester, 1, null);
    _move(tester, 4, null);
    await tester.pump();
    expect(fixture.value, 4);
    expect(fixture.renderer.state.physicalDetent, 4);
    expect(fixture.samples.every((s) => s.multiplier == 1), isTrue);
    _detector(tester).onPanCancel!();

    final count = fixture.samples.length;
    await fixture.mount(tester, accelerated: false);
    _start(tester, 0, 0);
    _move(tester, 1, 1);
    _move(tester, 4, 2);
    await tester.pump();
    expect(fixture.value, 8);
    expect(fixture.renderer.state.physicalDetent, 8);
    expect(fixture.samples, hasLength(count));
    _detector(tester).onPanCancel!();
  });

  testWidgets('physical angle wraps independently of the logical position', (
    tester,
  ) async {
    final fixture = _Fixture()..value = 38;
    await fixture.mount(tester);
    _start(tester, 38, 0);
    _move(tester, 39, 20);
    _move(tester, 40, 40);
    await tester.pump();
    expect(fixture.value, 49);
    expect(fixture.renderer.state.physicalDetent, 40);
    expect(fixture.renderer.state.rotationRadians, closeTo(0, 1e-10));
    _detector(tester).onPanCancel!();
  });

  testWidgets('fixed bounds and disabled rotary input produce no crossings', (
    tester,
  ) async {
    final fixture = _Fixture();
    await fixture.mount(tester, min: 0, max: 0);
    _start(tester, 0, 0);
    _move(tester, 1, 20);
    _move(tester, 4, 40);
    _move(tester, 2, 60);
    expect(fixture.value, 0);
    expect(fixture.events, isEmpty);
    expect(fixture.haptics.events, isEmpty);
    expect(
      fixture.samples.every((sample) => sample.physicalSteps == 0),
      isTrue,
    );
    _detector(tester).onPanCancel!();

    await fixture.mount(tester, enabled: false);
    expect(_detector(tester).onPanStart, isNull);
    expect(_detector(tester).onPanUpdate, isNull);
    expect(fixture.value, 0);
  });

  testWidgets('Canvas painter invalidates when only the visual angle changes', (
    tester,
  ) async {
    Future<void> mount(double offset) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: PrecisionDial(
            value: 0,
            onChanged: (_) {},
            rotationOffsetTurns: offset,
          ),
        ),
      ),
    );
    CustomPainter painter() => tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byType(PrecisionDial),
            matching: find.byType(CustomPaint),
          ),
        )
        .painter!;

    await mount(0);
    final original = painter();
    await mount(0.25);
    expect(painter().shouldRepaint(original), isTrue);
  });

  testWidgets('semantic steps remain single detents after acceleration', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      final fixture = _Fixture();
      await fixture.mount(tester);
      _start(tester, 0, 0);
      _move(tester, 1, 20);
      _move(tester, 2, 40);
      await tester.pump();
      _detector(tester).onPanCancel!();

      final node = tester.getSemantics(find.bySemanticsLabel('Rotary dial'));
      node.owner!.performAction(node.id, SemanticsAction.increase);
      await tester.pump();
      expect(fixture.value, 12);
      expect(fixture.renderer.state.physicalDetent, 3);
      expect(fixture.samples, hasLength(2));
      expect(fixture.haptics.events, hasLength(3));
    } finally {
      handle.dispose();
    }
  });
}
