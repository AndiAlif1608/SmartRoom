import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/device_model.dart';
import '../state/room_provider.dart';

class DeviceDetailPage extends StatefulWidget {
  const DeviceDetailPage({super.key, required this.device});

  final DeviceModel device;

  @override
  State<DeviceDetailPage> createState() => _DeviceDetailPageState();
}

class _DeviceDetailPageState extends State<DeviceDetailPage> {
  late DeviceModel _current;
  late double _simValue;

  @override
  void initState() {
    super.initState();
    _current = widget.device;
    _simValue = widget.device.lastValue;
  }

  @override
  Widget build(BuildContext context) {
    final room = context.watch<RoomProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(_current.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Lokasi: ${_current.location}'),
                  const SizedBox(height: 4),
                  Text('Jenis: ${_current.type}'),
                  const SizedBox(height: 4),
                  Text('Status: ${_current.status}'),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Saklar Perangkat'),
                    value: _current.isOn,
                    onChanged: (val) async {
                      await room.toggleDevice(_current, val);
                      setState(() {
                        _current = _current.copyWith(
                          status: val ? 'online' : 'offline',
                        );
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Simulasi Pembacaan Sensor (${_simValue.toStringAsFixed(1)}${_current.unit})',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Slider(
                    min: 16,
                    max: 42,
                    divisions: 52,
                    value: _simValue.clamp(16, 42),
                    onChanged: (v) => setState(() => _simValue = v),
                  ),
                  Text(
                    'Set point aktif: ${room.setPoint.toStringAsFixed(1)}°C',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () async {
                      final updated = _current.copyWith(
                        lastValue: _simValue,
                        automationEnabled: true,
                      );
                      await room.recordDeviceReading(updated);
                      setState(() {
                        _current = updated.copyWith(
                          status: _simValue > room.setPoint ? 'alert' : 'online',
                        );
                      });
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Pembacaan tersimpan ke lokal & log dicek.'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.sensors),
                    label: const Text('Kirim Pembacaan'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
