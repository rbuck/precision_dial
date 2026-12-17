import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:precision_dial/precision_dial.dart';

void main() {
  test('copyWith applies overrides without mutating the original', () {
    const original = PrecisionDialTheme();
    final copy = original.copyWith(
      backgroundColor: const Color(0xFF010203),
      outerRingWidth: 0.06,
      minorTickLength: 0.02,
    );
    expect(copy.backgroundColor, const Color(0xFF010203));
    expect(copy.outerRingWidth, 0.06);
    expect(copy.minorTickLength, 0.02);
    expect(original.backgroundColor, const Color(0xFF171B19));
    expect(original.outerRingWidth, 0.045);
    expect(original.minorTickLength, 0.035);
    expect(copy.outerTrackColor, original.outerTrackColor);
    expect(copy.outerTickColor, original.outerTickColor);
    expect(copy.majorTickColor, original.majorTickColor);
    expect(copy.innerDiscColor, original.innerDiscColor);
    expect(copy.innerRimColor, original.innerRimColor);
    expect(copy.innerTickColor, original.innerTickColor);
    expect(copy.indexColor, original.indexColor);
    expect(copy.recessHighlightColor, original.recessHighlightColor);
    expect(copy.innerRimWidth, original.innerRimWidth);
    expect(copy.majorTickLength, original.majorTickLength);
    expect(copy.secondaryTickLength, original.secondaryTickLength);
  });

  test('copyWith supports overriding every remaining theme field', () {
    const color = Color(0xFF123456);
    final copy = const PrecisionDialTheme().copyWith(
      outerTrackColor: color,
      outerTickColor: color,
      majorTickColor: color,
      innerDiscColor: color,
      innerRimColor: color,
      innerTickColor: color,
      indexColor: color,
      recessHighlightColor: color,
      innerRimWidth: 0.025,
      majorTickLength: 0.05,
      secondaryTickLength: 0.08,
    );
    expect(copy.outerTrackColor, color);
    expect(copy.outerTickColor, color);
    expect(copy.majorTickColor, color);
    expect(copy.innerDiscColor, color);
    expect(copy.innerRimColor, color);
    expect(copy.innerTickColor, color);
    expect(copy.indexColor, color);
    expect(copy.recessHighlightColor, color);
    expect(copy.innerRimWidth, 0.025);
    expect(copy.majorTickLength, 0.05);
    expect(copy.secondaryTickLength, 0.08);
  });
}
