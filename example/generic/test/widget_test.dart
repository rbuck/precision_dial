import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

  testWidgets('changing major interval keeps secondary configuration valid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const PrecisionDialExampleApp());
    final dialFinder = find.byType(PrecisionDial);
    final switchFinder = find.ancestor(
      of: find.text('Secondary-major divisions'),
      matching: find.byType(SwitchListTile),
    );
    final majorFinder = find.byWidgetPredicate(
      (widget) => widget is Slider && widget.min == 2 && widget.max == 12,
    );

    tester.widget<SwitchListTile>(switchFinder).onChanged!(false);
    await tester.pump();
    tester.widget<Slider>(majorFinder).onChanged!(7);
    await tester.pump();
    expect(
      tester
          .widget<PrecisionDial>(dialFinder)
          .divisionScheme
          .secondaryMajorInterval,
      isNull,
    );
    tester.widget<SwitchListTile>(switchFinder).onChanged!(true);
    await tester.pump();
    expect(
      tester
          .widget<PrecisionDial>(dialFinder)
          .divisionScheme
          .secondaryMajorInterval,
      21,
    );

    // A divisible interval may still be outside the example slider's range.
    tester.widget<Slider>(majorFinder).onChanged!(8);
    await tester.pump();
    tester.widget<Slider>(majorFinder).onChanged!(2);
    await tester.pump();
    expect(
      tester
          .widget<PrecisionDial>(dialFinder)
          .divisionScheme
          .secondaryMajorInterval,
      6,
    );
    expect(tester.takeException(), isNull);
  });
}
