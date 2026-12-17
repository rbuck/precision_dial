import 'package:material_ui/material_ui.dart';
import 'package:precision_dial/precision_dial.dart';

void main() {
  runApp(const GradBasedExample());
}

class GradBasedExample extends StatelessWidget {
  const GradBasedExample({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PrecisionDial — Grad Example',
      theme: ThemeData.dark(),
      home: const GradBasedPage(),
    );
  }
}

class GradBasedPage extends StatefulWidget {
  const GradBasedPage({super.key});

  @override
  State<GradBasedPage> createState() => _GradBasedPageState();
}

class _GradBasedPageState extends State<GradBasedPage> {
  static const int gradPerDetent = 8;
  static const int divisionsPerRotation = 50;

  int _drawMm = 0;

  int get _grad => _drawMm * gradPerDetent;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Grad-based dial')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$_drawMm mm',
              style: Theme.of(context).textTheme.displayLarge,
            ),
            const SizedBox(height: 8),
            Text('$_grad grad', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 40),
            PrecisionDial(
              value: _drawMm,
              onChanged: (value) {
                setState(() => _drawMm = value);
              },
              divisionsPerRotation: divisionsPerRotation,
              divisionScheme: const DivisionScheme(majorInterval: 10),
              semanticLabel: 'Bellows draw',
            ),
          ],
        ),
      ),
    );
  }
}
