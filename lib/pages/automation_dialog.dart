import 'package:flutter/material.dart';

class AutomationDialog extends StatefulWidget {
  const AutomationDialog({super.key, required this.initialTemp});

  final double initialTemp;

  @override
  State<AutomationDialog> createState() => _AutomationDialogState();
}

class _AutomationDialogState extends State<AutomationDialog> {
  static const double _minTemp = 16;
  static const double _maxTemp = 32;

  late double _temp;

  @override
  void initState() {
    super.initState();
    _temp = widget.initialTemp.clamp(_minTemp, _maxTemp);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Atur Set Point Ruangan',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Target Suhu',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_temp.toStringAsFixed(1)}°C',
                    style: TextStyle(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Slider(
              min: _minTemp,
              max: _maxTemp,
              divisions: 32,
              value: _temp,
              onChanged: (v) => setState(() => _temp = v),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(_temp),
              child: const Text('Simpan & Terapkan'),
            ),
          ],
        ),
      ),
    );
  }
}
