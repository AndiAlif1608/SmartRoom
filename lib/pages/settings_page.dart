import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/auth_provider.dart';
import '../state/room_provider.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    final room = context.watch<RoomProvider>();
    final auth = context.read<AuthProvider>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Mode Gelap'),
                value: room.darkMode,
                onChanged: (v) => room.updateSettings(
                  setPoint: room.setPoint,
                  useFahrenheit: room.useFahrenheit,
                  darkMode: v,
                ),
              ),
              SwitchListTile(
                title: const Text('Gunakan Satuan Fahrenheit'),
                value: room.useFahrenheit,
                onChanged: (v) => room.updateSettings(
                  setPoint: room.setPoint,
                  useFahrenheit: v,
                  darkMode: room.darkMode,
                ),
              ),
              ListTile(
                title: const Text('Set Point Default'),
                subtitle: Text('${room.setPoint.toStringAsFixed(1)}°C'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => room.updateRoomSetPoint(uid, 26.0),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => auth.signOut(),
          icon: const Icon(Icons.logout),
          label: const Text('Keluar dari Akun'),
        ),
      ],
    );
  }
}
