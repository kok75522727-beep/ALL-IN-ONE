import 'package:flutter/material.dart';

class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key});

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  final TextEditingController _inputCtrl = TextEditingController(text: '1');
  String _category = 'Length';

  double _convert(double val) {
    if (_category == 'Length') {
      // Kilometers to Miles
      return val * 0.621371;
    } else if (_category == 'Weight') {
      // Kilograms to Pounds
      return val * 2.20462;
    } else {
      // Celsius to Fahrenheit
      return (val * 9 / 5) + 32;
    }
  }

  String _unitsLabel() {
    if (_category == 'Length') return 'km  ->  mi';
    if (_category == 'Weight') return 'kg  ->  lb';
    return '°C  ->  °F';
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parsed = double.tryParse(_inputCtrl.text) ?? 0;
    final converted = _convert(parsed);

    return Scaffold(
      appBar: AppBar(title: const Text('Unit Converter')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Length', label: Text('Length')),
                ButtonSegment(value: 'Weight', label: Text('Weight')),
                ButtonSegment(value: 'Temp', label: Text('Temp')),
              ],
              selected: {_category},
              onSelectionChanged: (s) => setState(() => _category = s.first),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _inputCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Value (${_unitsLabel()})',
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 24),
            Text(
              converted.toStringAsFixed(4),
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
