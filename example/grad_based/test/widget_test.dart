import 'package:flutter_test/flutter_test.dart';
import 'package:precision_dial_grad_example/main.dart';
import 'package:precision_dial/precision_dial.dart';

void main() {
  testWidgets('grad-based example renders', (WidgetTester tester) async {
    await tester.pumpWidget(const GradBasedExample());

    expect(find.text('Grad-based dial'), findsOneWidget);
    expect(find.text('0 mm'), findsOneWidget);
    expect(find.text('0 grad'), findsOneWidget);
  });

  testWidgets('signed detents map to cumulative millimeters and gradians', (
    tester,
  ) async {
    await tester.pumpWidget(const GradBasedExample());
    final finder = find.byType(PrecisionDial);
    var dial = tester.widget<PrecisionDial>(finder);
    expect(dial.divisionsPerRotation, 50);
    expect(dial.divisionScheme.majorInterval, 10);
    expect(dial.divisionScheme.secondaryMajorInterval, isNull);
    expect(dial.minValue, isNull);
    expect(dial.maxValue, isNull);

    dial.onChanged(51);
    await tester.pump();
    expect(find.text('51 mm'), findsOneWidget);
    expect(find.text('408 grad'), findsOneWidget);
    dial = tester.widget<PrecisionDial>(finder);
    expect(dial.value, 51);

    dial.onChanged(-1);
    await tester.pump();
    expect(find.text('-1 mm'), findsOneWidget);
    expect(find.text('-8 grad'), findsOneWidget);
  });
}
