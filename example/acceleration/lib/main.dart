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
  bool _accelerated = true;
  bool _bounded = true;
  DetentAccelerationSample? _sample;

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
