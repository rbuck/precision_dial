import 'package:material_ui/material_ui.dart';
import 'package:precision_dial/precision_dial.dart';

void main() => runApp(const PrecisionDialExampleApp());

class PrecisionDialExampleApp extends StatelessWidget {
  const PrecisionDialExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PrecisionDial laboratory',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE49A58),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF111513),
        useMaterial3: true,
      ),
      home: const DialLaboratoryPage(),
    );
  }
}

class DialLaboratoryPage extends StatefulWidget {
  const DialLaboratoryPage({super.key});

  @override
  State<DialLaboratoryPage> createState() => _DialLaboratoryPageState();
}

class _DialLaboratoryPageState extends State<DialLaboratoryPage> {
  int _value = 0;
  int _divisions = 60;
  int _major = 5;
  int _secondary = 15;
  bool _secondaryEnabled = true;
  bool _hapticsEnabled = true;
  bool _enabled = true;
  DialHapticStrength _minor = DialHapticStrength.light;
  DialHapticStrength _majorHaptic = DialHapticStrength.medium;
  DialHapticStrength _secondaryHaptic = DialHapticStrength.strong;
  String _finish = 'Graphite';
  bool _customRenderer = false;
  final List<String> _events = [];

  PrecisionDialTheme get _theme {
    switch (_finish) {
      case 'Aluminium':
        return const PrecisionDialTheme(
          backgroundColor: Color(0xFF15191A),
          outerTrackColor: Color(0xFF747D7D),
          outerTickColor: Color(0xFFBEC4C1),
          majorTickColor: Color(0xFFE4B77D),
          innerDiscColor: Color(0xFF929B99),
          innerRimColor: Color(0xFFD1D5D2),
          innerTickColor: Color(0xFF343B3A),
          indexColor: Color(0xFFE4B77D),
          recessHighlightColor: Color(0x55FFFFFF),
        );
      case 'Bronze':
        return const PrecisionDialTheme(
          backgroundColor: Color(0xFF171411),
          outerTrackColor: Color(0xFF574638),
          outerTickColor: Color(0xFF9D8A70),
          majorTickColor: Color(0xFFE1B779),
          innerDiscColor: Color(0xFF514333),
          innerRimColor: Color(0xFF80694B),
          innerTickColor: Color(0xFF211B15),
          indexColor: Color(0xFFE1B779),
          recessHighlightColor: Color(0x44E1B779),
        );
      default:
        return const PrecisionDialTheme();
    }
  }

  void _record(DialDivisionEvent event) {
    final label = switch (event.level) {
      DialDivisionLevel.minor => 'MINOR',
      DialDivisionLevel.major => 'MAJOR',
      DialDivisionLevel.secondaryMajor => 'SECONDARY',
    };
    setState(() {
      _events.insert(
        0,
        '$label  •  detent ${event.detent}  •  '
        '${event.direction > 0 ? 'CW' : 'CCW'}',
      );
      if (_events.length > 12) _events.removeLast();
    });
  }

  @override
  Widget build(BuildContext context) {
    final secondaryInterval = _secondaryEnabled ? _secondary : null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('PrecisionDial laboratory'),
        actions: [
          IconButton(
            tooltip: 'Reset detent count',
            onPressed: () => setState(() => _value = 0),
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Center(
              child: Text(
                '$_value',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                'CUMULATIVE DETENTS',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  letterSpacing: 2,
                  color: Colors.white54,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: PrecisionDial(
                value: _value,
                onChanged: (value) => setState(() => _value = value),
                onDivisionCrossed: _record,
                divisionsPerRotation: _divisions,
                divisionScheme: DivisionScheme(
                  majorInterval: _major,
                  secondaryMajorInterval: secondaryInterval,
                ),
                hapticsConfiguration: DialHapticsConfiguration(
                  enabled: _hapticsEnabled,
                  minor: _minor,
                  major: _majorHaptic,
                  secondaryMajor: _secondaryHaptic,
                ),
                theme: _theme,
                renderer: _customRenderer
                    ? const AccentOverlayRenderer()
                    : null,
                enabled: _enabled,
                size: 320,
              ),
            ),
            const SizedBox(height: 18),
            _sectionTitle(context, 'DIVISIONS'),
            _sliderRow(
              label: 'Minor divisions / rotation',
              value: _divisions.toDouble(),
              min: 12,
              max: 120,
              divisions: 18,
              display: '$_divisions',
              onChanged: (v) => setState(() {
                _divisions = v.round();
                _value = 0;
              }),
            ),
            _sliderRow(
              label: 'Major interval',
              value: _major.toDouble(),
              min: 2,
              max: 12,
              divisions: 10,
              display: 'Every $_major',
              onChanged: (v) => setState(() {
                _major = v.round();
                if (_secondary % _major != 0 ||
                    _secondary < _major * 2 ||
                    _secondary > _major * 6) {
                  _secondary = _major * 3;
                }
              }),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Secondary-major divisions'),
              value: _secondaryEnabled,
              onChanged: (v) => setState(() => _secondaryEnabled = v),
            ),
            if (_secondaryEnabled)
              _sliderRow(
                label: 'Secondary-major interval',
                value: _secondary.toDouble(),
                min: _major * 2,
                max: _major * 6,
                divisions: 4,
                display: 'Every $_secondary',
                onChanged: (v) => setState(() {
                  _secondary = v.round();
                }),
              ),
            const Divider(height: 28),
            _sectionTitle(context, 'HAPTICS'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Haptic feedback'),
              value: _hapticsEnabled,
              onChanged: (v) => setState(() => _hapticsEnabled = v),
            ),
            _strengthDropdown(
              'Minor',
              _minor,
              (v) => setState(() => _minor = v!),
            ),
            _strengthDropdown(
              'Major',
              _majorHaptic,
              (v) => setState(() => _majorHaptic = v!),
            ),
            _strengthDropdown(
              'Secondary major',
              _secondaryHaptic,
              (v) => setState(() => _secondaryHaptic = v!),
            ),
            const Divider(height: 28),
            _sectionTitle(context, 'APPEARANCE'),
            DropdownButtonFormField<String>(
              initialValue: _finish,
              decoration: const InputDecoration(labelText: 'Material preset'),
              items: const ['Graphite', 'Aluminium', 'Bronze']
                  .map(
                    (name) => DropdownMenuItem(value: name, child: Text(name)),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _finish = v!),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Custom renderer overlay'),
              subtitle: const Text(
                'Demonstrates application-supplied renderer injection',
              ),
              value: _customRenderer,
              onChanged: (v) => setState(() => _customRenderer = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Control enabled'),
              value: _enabled,
              onChanged: (v) => setState(() => _enabled = v),
            ),
            const Divider(height: 28),
            _sectionTitle(context, 'DIVISION EVENT MONITOR'),
            Text(
              'Events are listed as the dial crosses detents. '
              'Secondary-major events take precedence over major events.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.white60),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1B211E),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(12),
              child: _events.isEmpty
                  ? const Text('Rotate the dial to generate events.')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _events
                          .map(
                            (event) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Text(
                                event,
                                style: const TextStyle(
                                  fontFeatures: [],
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      title,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        letterSpacing: 1.8,
      ),
    ),
  );

  Widget _sliderRow({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String display,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text(display, style: const TextStyle(color: Colors.white70)),
          ],
        ),
        Slider(
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _strengthDropdown(
    String label,
    DialHapticStrength value,
    ValueChanged<DialHapticStrength?> onChanged,
  ) {
    return DropdownButtonFormField<DialHapticStrength>(
      initialValue: value,
      decoration: InputDecoration(labelText: '$label haptic'),
      items: DialHapticStrength.values
          .map(
            (strength) =>
                DropdownMenuItem(value: strength, child: Text(strength.name)),
          )
          .toList(),
      onChanged: onChanged,
    );
  }
}

/// Example of an application-owned renderer. It delegates the dial geometry
/// to the package's Canvas renderer and adds an application-specific centre
/// treatment. A production renderer can replace the entire drawing pipeline
/// and use app-owned shaders instead.
class AccentOverlayRenderer implements PrecisionDialRenderer {
  const AccentOverlayRenderer();

  @override
  Widget build(
    BuildContext context,
    PrecisionDialRenderState state,
    PrecisionDialTheme theme,
  ) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const CanvasPrecisionDialRenderer().build(context, state, theme),
        IgnorePointer(
          child: Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: theme.majorTickColor.withValues(alpha: 0.45),
                  width: 1.2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
