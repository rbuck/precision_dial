import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:precision_dial/precision_dial.dart';
import 'package:precision_dial_acceleration_example/main.dart';

void main() {
  testWidgets('acceleration laboratory exposes an editable gain profile', (
    tester,
  ) async {
    await tester.pumpWidget(const AccelerationExample());
    final finder = find.byType(PrecisionDial);
    final dial = tester.widget<PrecisionDial>(finder);
    expect(dial.value, 0);
    expect(dial.minValue, 0);
    expect(dial.maxValue, 500);
    final policy = dial.acceleration! as ThresholdAcceleration;
    expect(policy.tiers.map((tier) => tier.multiplier), [2, 3, 10]);

    dial.onChanged(11);
    dial.onAccelerationSample!(
      const DetentAccelerationSample(
        motion: DetentMotion(
          angularVelocity: 400,
          direction: 1,
          previousMultiplier: 1,
        ),
        multiplier: 10,
        physicalSteps: 1,
        physicalDetent: 2,
        logicalValue: 11,
      ),
    );
    await tester.pump();
    expect(tester.widget<PrecisionDial>(finder).value, 11);
    expect(find.text('Gain: 10×'), findsOneWidget);
    expect(find.text('Physical detent: 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Reset position'));
    await tester.pump();
    expect(tester.widget<PrecisionDial>(finder).value, 0);
  });

  testWidgets('cadence settings retain state across ordinary rebuilds', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AccelerationExample());
    final dialFinder = find.byType(PrecisionDial);
    final cadenceFinder = find.byKey(const ValueKey('haptic-cadence'));

    final unrestricted = tester.widget<PrecisionDial>(dialFinder).haptics;
    final cadence = tester.widget<DropdownButton<int>>(cadenceFinder);
    expect(cadence.value, 0);
    cadence.onChanged!(40);
    await tester.pump();
    final configured = tester.widget<PrecisionDial>(dialFinder);
    expect(configured.haptics, isNot(same(unrestricted)));
    expect(tester.widget<DropdownButton<int>>(cadenceFinder).value, 40);

    // One first request is always accepted. Counts refer to dispatch
    // attempts, not confirmation of a physical actuator pulse.
    configured.haptics.trigger(
      const DialDivisionEvent(
        detent: 1,
        level: DialDivisionLevel.minor,
        direction: 1,
      ),
      configured.hapticsConfiguration,
    );
    configured.onChanged(1);
    await tester.pump();
    expect(
      tester.widget<PrecisionDial>(dialFinder).haptics,
      same(configured.haptics),
    );
    expect(find.text('Haptic requests: 1'), findsOneWidget);
    expect(find.text('Haptic forwarded: 1'), findsOneWidget);

    await tester.tap(find.byTooltip('Reset position'));
    await tester.pump();
    expect(find.text('Haptic requests: 0'), findsOneWidget);
    expect(find.text('Haptic forwarded: 0'), findsOneWidget);
  });
}
