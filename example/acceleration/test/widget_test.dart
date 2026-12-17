import 'package:flutter_test/flutter_test.dart';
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
}
