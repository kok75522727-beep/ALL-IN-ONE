import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key});

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  final TextEditingController _inputCtrl = TextEditingController(text: '1');
  String _category = 'Length';
  bool _reversed = false;

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  String _fromUnit() {
    if (_category == 'Length') return _reversed ? 'mi' : 'km';
    if (_category == 'Weight') return _reversed ? 'lb' : 'kg';
    return _reversed ? '°F' : '°C';
  }

  String _toUnit() {
    if (_category == 'Length') return _reversed ? 'km' : 'mi';
    if (_category == 'Weight') return _reversed ? 'kg' : 'lb';
    return _reversed ? '°C' : '°F';
  }

  double _convert(double val) {
    if (_category == 'Length') {
      return _reversed ? val / 0.621371 : val * 0.621371;
    } else if (_category == 'Weight') {
      return _reversed ? val / 2.20462 : val * 2.20462;
    } else {
      return _reversed ? (val - 32) * 5 / 9 : (val * 9 / 5) + 32;
    }
  }

  List<String> _presets() {
    if (_category == 'Length') return ['1', '5', '10', '42.195'];
    if (_category == 'Weight') return ['1', '5', '50', '100'];
    return ['0', '25', '37', '100'];
  }

  @override
  Widget build(BuildContext context) {
    final rawText = _inputCtrl.text.trim();
    final parsed = double.tryParse(rawText);
    final hasValidInput = parsed != null;
    final converted = hasValidInput ? _convert(parsed) : 0.0;
    final formattedResult =
        hasValidInput ? converted.toStringAsFixed(4) : '—';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Unit Converter')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Length', label: Text('Length')),
                ButtonSegment(value: 'Weight', label: Text('Weight')),
                ButtonSegment(value: 'Temp', label: Text('Temp')),
              ],
              selected: {_category},
              onSelectionChanged: (s) {
                setState(() {
                  _category = s.first;
                  _reversed = false;
                });
              },
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets().map((preset) {
                return ActionChip(
                  label: Text('$preset ${_fromUnit()}'),
                  onPressed: () {
                    _inputCtrl.text = preset;
                    setState(() {});
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _inputCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              decoration: InputDecoration(
                labelText: 'Value (${_fromUnit()})',
                border: const OutlineInputBorder(),
                suffixIcon: _inputCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _inputCtrl.clear();
                          setState(() {});
                        },
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            Center(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _reversed = !_reversed),
                icon: const Icon(Icons.swap_vert),
                label: Text('Swap (${_fromUnit()} ↔ ${_toUnit()})'),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B)
                    : Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withOpacity(0.45),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Theme.of(context).dividerColor.withOpacity(0.35),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    '${_fromUnit()}  →  ${_toUnit()}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    hasValidInput ? '$formattedResult ${_toUnit()}' : 'Invalid number',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (hasValidInput) ...[
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: '$formattedResult ${_toUnit()}'),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Converted value copied')),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copy Result'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
