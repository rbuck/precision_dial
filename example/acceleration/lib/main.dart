import 'package:material_ui/material_ui.dart';
import 'package:precision_dial/precision_dial.dart';

void main() => runApp(const AccelerationExample());

class AccelerationExample extends StatelessWidget {
  const AccelerationExample({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Precision Dial — Acceleration',
      theme: ThemeData.dark(),
      home: const _AccelerationPage(),
    );
  }
}

class _AccelerationPage extends StatefulWidget {
  const _AccelerationPage();

  @override
  State<_AccelerationPage> createState() => _AccelerationPageState();
}

class _AccelerationPageState extends State<_AccelerationPage> {
  int _value = 0;
  int _resetGeneration = 0;
  int _thresholdScale = 100;
  int _coarseGain = 10;
  int _smoothingMs = 60;
  int _hapticIntervalMs = 0;
  bool _prioritizeMajor = true;
  late _CountingHaptics _requestedHaptics;
  late _CountingHaptics _forwardedHaptics;
  bool _accelerated = true;
  bool _bounded = true;
  DetentAccelerationSample? _sample;

  @override
  void initState() {
    super.initState();
    _configureHaptics();
  }

  // Cadence and counters survive ordinary controlled-value rebuilds.
  // Changing the profile or resetting the instrument starts a fresh session.
  void _configureHaptics() {
    _forwardedHaptics = _CountingHaptics(const FlutterDialHaptics());
    final interval = Duration(milliseconds: _hapticIntervalMs);
    final DialHaptics dispatcher = _hapticIntervalMs == 0
        ? _forwardedHaptics
        : ThrottledDialHaptics(
            delegate: _forwardedHaptics,
            minimumInterval: interval,
            minimumMinorInterval: _prioritizeMajor ? null : interval,
          );
    _requestedHaptics = _CountingHaptics(dispatcher);
  }

  int _scaled(int velocity) => velocity * _thresholdScale ~/ 100;

  ThresholdAcceleration get _policy => ThresholdAcceleration(
    tiers: [
      AccelerationTier(
        enterVelocity: _scaled(100),
        exitVelocity: _scaled(80),
        multiplier: 2,
      ),
      AccelerationTier(
        enterVelocity: _scaled(200),
        exitVelocity: _scaled(160),
        multiplier: 3,
      ),
      AccelerationTier(
        enterVelocity: _scaled(340),
        exitVelocity: _scaled(280),
        multiplier: _coarseGain,
      ),
    ],
    smoothingWindow: Duration(milliseconds: _smoothingMs),
  );

  @override
  Widget build(BuildContext context) {
    final sample = _sample;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Acceleration laboratory'),
        actions: [
          IconButton(
            tooltip: 'Reset position',
            onPressed: () => setState(() {
              _value = 0;
              _resetGeneration++;
              _sample = null;
              _configureHaptics();
            }),
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: Text(
                '$_value',
                style: Theme.of(context).textTheme.displayLarge,
              ),
            ),
            const Center(child: Text('Logical detents')),
            const SizedBox(height: 16),
            Center(
              child: PrecisionDial(
                key: ValueKey(_resetGeneration),
                value: _value,
                onChanged: (value) => setState(() => _value = value),
                haptics: _requestedHaptics,
                acceleration: _accelerated ? _policy : null,
                onAccelerationSample: (sample) =>
                    setState(() => _sample = sample),
                minValue: _bounded ? 0 : null,
                maxValue: _bounded ? 500 : null,
                divisionsPerRotation: 50,
                divisionScheme: const DivisionScheme(
                  majorInterval: 5,
                  secondaryMajorInterval: 10,
                ),
                size: 280,
              ),
            ),
            const SizedBox(height: 16),
            const Text('Last pointer sample'),
            Text('Velocity: ${sample?.motion.angularVelocity ?? 0} grad/s'),
            Text('Gain: ${sample?.multiplier ?? 1}×'),
            Text('Physical detent: ${sample?.physicalDetent ?? '—'}'),
            Text('Accepted physical steps: ${sample?.physicalSteps ?? 0}'),
            Text('Haptic requests: ${_requestedHaptics.requests}'),
            Text('Haptic forwarded: ${_forwardedHaptics.requests}'),
            const Divider(),
            const Text('Haptic cadence'),
            DropdownButton<int>(
              key: const ValueKey('haptic-cadence'),
              value: _hapticIntervalMs,
              items: const [
                DropdownMenuItem(value: 0, child: Text('Unrestricted')),
                DropdownMenuItem(value: 25, child: Text('25 ms')),
                DropdownMenuItem(value: 40, child: Text('40 ms')),
                DropdownMenuItem(value: 60, child: Text('60 ms')),
              ],
              onChanged: (value) {
                if (value == null || value == _hapticIntervalMs) return;
                setState(() {
                  _hapticIntervalMs = value;
                  _configureHaptics();
                });
              },
            ),
            SwitchListTile(
              title: const Text('Favor major and secondary-major feedback'),
              value: _prioritizeMajor,
              onChanged: _hapticIntervalMs == 0
                  ? null
                  : (value) => setState(() {
                      _prioritizeMajor = value;
                      _configureHaptics();
                    }),
            ),
            const Divider(),
            SwitchListTile(
              title: const Text('Velocity acceleration'),
              value: _accelerated,
              onChanged: (value) => setState(() {
                _accelerated = value;
                _sample = null;
              }),
            ),
            SwitchListTile(
              title: const Text('Hard stops (0–500)'),
              value: _bounded,
              onChanged: (value) => setState(() {
                _bounded = value;
                if (value) _value = _value.clamp(0, 500).toInt();
                _sample = null;
              }),
            ),
            Text('Velocity threshold scale: $_thresholdScale%'),
            Slider(
              value: _thresholdScale.toDouble(),
              min: 50,
              max: 200,
              divisions: 30,
              onChanged: (value) =>
                  setState(() => _thresholdScale = value.round()),
            ),
            Text(
              'Enter (grad/s): ${_scaled(100)}, '
              '${_scaled(200)}, ${_scaled(340)}',
            ),
            Text('Coarse gain: $_coarseGain×'),
            Slider(
              value: _coarseGain.toDouble(),
              min: 4,
              max: 20,
              divisions: 16,
              onChanged: (value) => setState(() => _coarseGain = value.round()),
            ),
            Text('Smoothing: $_smoothingMs ms'),
            Slider(
              value: _smoothingMs.toDouble(),
              min: 0,
              max: 120,
              divisions: 12,
              onChanged: (value) =>
                  setState(() => _smoothingMs = value.round()),
            ),
          ],
        ),
      ),
    );
  }
}

// Example-only instrumentation. Counts forwarded requests, not vibrations
// confirmed by the device; the platform API does not expose that information.
class _CountingHaptics implements DialHaptics {
  _CountingHaptics(this.delegate);

  final DialHaptics delegate;
  int requests = 0;

  @override
  void trigger(
    DialDivisionEvent event,
    DialHapticsConfiguration configuration,
  ) {
    if (configuration.enabled &&
        configuration.strengthFor(event.level) != DialHapticStrength.off) {
      requests++;
    }
    delegate.trigger(event, configuration);
  }
}
