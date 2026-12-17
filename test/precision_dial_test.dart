import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:precision_dial/precision_dial.dart';

class RecordingHaptics implements DialHaptics {
  final events = <DialDivisionEvent>[];

  @override
  void trigger(
    DialDivisionEvent event,
    DialHapticsConfiguration configuration,
  ) {
    events.add(event);
  }
}

void main() {
  testWidgets('renders with fixed scale and accepts controlled value', (
    tester,
  ) async {
    var value = 0;
    final haptics = RecordingHaptics();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) => PrecisionDial(
                value: value,
                onChanged: (next) => setState(() => value = next),
                haptics: haptics,
                size: 260,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(PrecisionDial), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PrecisionDial),
        matching: find.byType(CustomPaint),
      ),
      findsOneWidget,
    );
  });
  testWidgets('semantic steps report values and division events', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      var value = 0;
      final haptics = RecordingHaptics();
      final events = <DialDivisionEvent>[];

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => PrecisionDial(
              value: value,
              onChanged: (next) => setState(() => value = next),
              onDivisionCrossed: events.add,
              haptics: haptics,
            ),
          ),
        ),
      );

      final finder = find.bySemanticsLabel('Rotary dial');
      var node = tester.getSemantics(finder);
      expect(node.getSemanticsData().value, '0');
      expect(node.getSemanticsData().increasedValue, '1');
      expect(node.getSemanticsData().decreasedValue, '-1');

      node.owner!.performAction(node.id, SemanticsAction.increase);
      await tester.pump();
      expect(value, 1);
      node = tester.getSemantics(finder);
      node.owner!.performAction(node.id, SemanticsAction.decrease);
      await tester.pump();
      expect(value, 0);
      expect(events.map((event) => event.detent), [1, 0]);
      expect(events.map((event) => event.direction), [1, -1]);
      expect(haptics.events, events);
    } finally {
      handle.dispose();
    }
  });
  testWidgets('bounded dial restores silently and reverses at limit', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      var value = 75;
      final haptics = RecordingHaptics();
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => PrecisionDial(
              value: value,
              minValue: 0,
              maxValue: 75,
              onChanged: (next) => setState(() => value = next),
              haptics: haptics,
            ),
          ),
        ),
      );
      expect(haptics.events, isEmpty);
      final finder = find.bySemanticsLabel('Rotary dial');
      final node = tester.getSemantics(finder);
      expect(node.getSemanticsData().increasedValue, isEmpty);
      node.owner!.performAction(node.id, SemanticsAction.decrease);
      await tester.pump();
      expect(value, 74);
      expect(haptics.events.single.detent, 74);
    } finally {
      handle.dispose();
    }
  });
  testWidgets('gesture clamps travel and reverses without dead travel', (
    tester,
  ) async {
    var value = 0;
    final haptics = RecordingHaptics();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) => PrecisionDial(
              value: value,
              minValue: 0,
              maxValue: 5,
              divisionsPerRotation: 50,
              onChanged: (next) => setState(() => value = next),
              haptics: haptics,
            ),
          ),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(PrecisionDial));
    Offset point(double detents) {
      final angle = detents * 2 * math.pi / 50;
      return center + Offset(100 * math.cos(angle), 100 * math.sin(angle));
    }

    final gesture = await tester.startGesture(point(0));
    await gesture.moveTo(point(3));
    await tester.pump();
    await gesture.moveTo(point(15));
    await tester.pump();
    expect(value, 5);
    final count = haptics.events.length;
    await gesture.moveTo(point(20));
    await tester.pump();
    expect(value, 5);
    expect(haptics.events.length, count);
    await gesture.moveTo(point(19));
    await tester.pump();
    expect(value, 4);
    expect(haptics.events.last.direction, -1);
    await gesture.cancel();
    await tester.pump();
  });
  testWidgets('integer tracking preserves travel for arbitrary divisions', (
    tester,
  ) async {
    const divisions = 7;
    var value = 0;
    final haptics = RecordingHaptics();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) => PrecisionDial(
              value: value,
              divisionsPerRotation: divisions,
              onChanged: (next) => setState(() => value = next),
              haptics: haptics,
            ),
          ),
        ),
      ),
    );
    final detector = tester.widget<GestureDetector>(
      find
          .descendant(
            of: find.byType(PrecisionDial),
            matching: find.byType(GestureDetector),
          )
          .first,
    );
    // Drive the gesture callbacks directly to avoid drag recognition slop.
    Offset point(int sample) {
      final angle = 2 * math.pi * (sample % 100) / 100;
      return const Offset(140, 140) +
          Offset(100 * math.cos(angle), 100 * math.sin(angle));
    }

    detector.onPanStart!(DragStartDetails(localPosition: point(0)));
    for (var i = 1; i <= 2000; i++) {
      detector.onPanUpdate!(
        DragUpdateDetails(globalPosition: point(i), localPosition: point(i)),
      );
    }
    expect(value, 20 * divisions);
    for (var i = 1999; i >= 0; i--) {
      detector.onPanUpdate!(
        DragUpdateDetails(globalPosition: point(i), localPosition: point(i)),
      );
    }
    expect(value, 0);
    expect(haptics.events.length, 40 * divisions);
    detector.onPanCancel!();
    await tester.pump();
  });
  testWidgets('center button owns its circular touch region', (tester) async {
    var value = 0;
    var presses = 0;
    final haptics = RecordingHaptics();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) => PrecisionDial(
              value: value,
              onChanged: (next) => setState(() => value = next),
              onCenterPressed: () => presses++,
              haptics: haptics,
            ),
          ),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(PrecisionDial));
    await tester.tapAt(center);
    await tester.pump();
    expect(presses, 1);
    expect(value, 0);

    // A center-origin drag remains non-rotary even after leaving the button.
    final centerDrag = await tester.startGesture(center);
    await centerDrag.moveTo(center + const Offset(100, 0));
    await centerDrag.moveTo(center + const Offset(0, 100));
    await centerDrag.up();
    await tester.pump();
    expect(presses, 1);
    expect(value, 0);
    expect(haptics.events, isEmpty);

    // This start is inside the button's bounding square but outside its circle.
    // It must still perform rotation, not be swallowed by the button.
    final rotary = await tester.startGesture(center + const Offset(55, 55));
    await rotary.moveTo(center + const Offset(0, 78));
    await tester.pump();
    await rotary.moveTo(center + const Offset(-78, 0));
    await tester.pump();
    await rotary.up();
    expect(value, greaterThan(0));
    expect(presses, 1);
    expect(haptics.events, isNotEmpty);
  });
}
