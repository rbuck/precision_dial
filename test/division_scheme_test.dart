import 'package:flutter_test/flutter_test.dart';
import 'package:precision_dial/precision_dial.dart';

void main() {
  group('DivisionScheme', () {
    const scheme = DivisionScheme(majorInterval: 5, secondaryMajorInterval: 15);

    test('classifies minor divisions', () {
      expect(scheme.classify(1), DialDivisionLevel.minor);
      expect(scheme.classify(4), DialDivisionLevel.minor);
    });

    test('classifies major divisions', () {
      expect(scheme.classify(5), DialDivisionLevel.major);
      expect(scheme.classify(10), DialDivisionLevel.major);
    });

    test('secondary major takes precedence', () {
      expect(scheme.classify(15), DialDivisionLevel.secondaryMajor);
      expect(scheme.classify(30), DialDivisionLevel.secondaryMajor);
    });

    test('works with negative cumulative detents', () {
      expect(scheme.classify(-5), DialDivisionLevel.major);
      expect(scheme.classify(-15), DialDivisionLevel.secondaryMajor);
    });
    test('zero is the highest configured division level', () {
      expect(scheme.classify(0), DialDivisionLevel.secondaryMajor);
      expect(const DivisionScheme().classify(0), DialDivisionLevel.major);
    });

    test('works without a secondary-major interval', () {
      const scheme = DivisionScheme(majorInterval: 10);
      expect(scheme.classify(-1), DialDivisionLevel.minor);
      expect(scheme.classify(10), DialDivisionLevel.major);
      expect(scheme.classify(30), DialDivisionLevel.major);
    });

    test('rejects invalid interval configurations in debug mode', () {
      DivisionScheme schemeWith(int major, int? secondary) => DivisionScheme(
        majorInterval: major,
        secondaryMajorInterval: secondary,
      );

      expect(() => schemeWith(0, null), throwsAssertionError);
      expect(() => schemeWith(5, 0), throwsAssertionError);
      expect(() => schemeWith(5, 12), throwsAssertionError);
    });
  });
}
