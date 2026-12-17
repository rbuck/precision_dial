import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:precision_dial/precision_dial.dart';

void main() {
  test('strength configuration maps each level independently', () {
    const configuration = DialHapticsConfiguration(
      enabled: false,
      minor: DialHapticStrength.off,
      major: DialHapticStrength.strong,
      secondaryMajor: DialHapticStrength.light,
    );
    expect(configuration.enabled, isFalse);
    expect(
      configuration.strengthFor(DialDivisionLevel.minor),
      DialHapticStrength.off,
    );
    expect(
      configuration.strengthFor(DialDivisionLevel.major),
      DialHapticStrength.strong,
    );
    expect(
      configuration.strengthFor(DialDivisionLevel.secondaryMajor),
      DialHapticStrength.light,
    );
  });

  testWidgets('default dispatcher maps strengths to platform feedback', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });

    const haptics = FlutterDialHaptics();
    for (final level in DialDivisionLevel.values) {
      haptics.trigger(
        DialDivisionEvent(detent: 1, level: level, direction: 1),
        const DialHapticsConfiguration(),
      );
    }
    await tester.pump();
    expect(calls.map((call) => call.method), [
      'HapticFeedback.vibrate',
      'HapticFeedback.vibrate',
      'HapticFeedback.vibrate',
    ]);
    expect(calls.map((call) => call.arguments), [
      'HapticFeedbackType.selectionClick',
      'HapticFeedbackType.mediumImpact',
      'HapticFeedbackType.heavyImpact',
    ]);

    calls.clear();
    const event = DialDivisionEvent(
      detent: 1,
      level: DialDivisionLevel.minor,
      direction: 1,
    );
    haptics.trigger(event, const DialHapticsConfiguration(enabled: false));
    haptics.trigger(
      event,
      const DialHapticsConfiguration(minor: DialHapticStrength.off),
    );
    await tester.pump();
    expect(calls, isEmpty);
  });

  testWidgets('unavailable platform haptics do not leak asynchronous errors', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    const haptics = FlutterDialHaptics();
    const configuration = DialHapticsConfiguration();

    for (final exception in [
      MissingPluginException('No haptic implementation'),
      PlatformException(code: 'unsupported'),
    ]) {
      var calls = 0;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        calls++;
        throw exception;
      });
      for (final level in DialDivisionLevel.values) {
        haptics.trigger(
          DialDivisionEvent(detent: 1, level: level, direction: 1),
          configuration,
        );
      }
      await tester.pump();
      expect(calls, 3);
      expect(tester.takeException(), isNull);
    }
  });
}
