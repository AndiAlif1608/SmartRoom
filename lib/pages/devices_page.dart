import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/device_model.dart';
import '../state/room_provider.dart';
import 'add_device_dialog.dart';
import 'device_detail_page.dart';

class DevicesPage extends StatelessWidget {
  const DevicesPage({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    final room = context.watch<RoomProvider>();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final device = await showDialog<DeviceModel>(
            context: context,
            builder: (_) => AddDeviceDialog(
              uid: uid,
              defaultTargetTemp: room.setPoint,
            ),
          );
          if (device != null) {
            await room.toggleDevice(device, true);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: StreamBuilder<List<DeviceModel>>(
        stream: room.watchDevices(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final devices = snapshot.data ?? room.devices;
          if (devices.isEmpty) {
            return const Center(child: Text('Belum ada perangkat.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: devices.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final d = devices[index];
              return Card(
                child: ListTile(
                  title: Text(d.name),
                  subtitle: Text('${d.location} • ${d.lastValue.toStringAsFixed(1)}${d.unit}'),
                  trailing: Switch(
                    value: d.isOn,
                    onChanged: (v) => room.toggleDevice(d, v),
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DeviceDetailPage(device: d),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
