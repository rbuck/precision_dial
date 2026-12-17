import 'package:flutter_test/flutter_test.dart';
import 'package:precision_dial/precision_dial.dart';
import 'package:precision_dial_example/main.dart';

void main() {
  testWidgets('showcase initializes and resets a controlled detent value', (
    tester,
  ) async {
    await tester.pumpWidget(const PrecisionDialExampleApp());

    final dialFinder = find.byType(PrecisionDial);
    var dial = tester.widget<PrecisionDial>(dialFinder);
    expect(dial.value, 0);
    expect(dial.divisionsPerRotation, 60);
    expect(dial.divisionScheme.majorInterval, 5);
    expect(dial.divisionScheme.secondaryMajorInterval, 15);
    expect(dial.enabled, isTrue);
    expect(find.text('CUMULATIVE DETENTS'), findsOneWidget);

    dial.onChanged(-7);
    await tester.pump();
    expect(find.text('-7'), findsOneWidget);
    dial = tester.widget<PrecisionDial>(dialFinder);
    expect(dial.value, -7);

    await tester.tap(find.byTooltip('Reset detent count'));
    await tester.pump();
    expect(tester.widget<PrecisionDial>(dialFinder).value, 0);
    expect(find.text('-7'), findsNothing);
  });
}
