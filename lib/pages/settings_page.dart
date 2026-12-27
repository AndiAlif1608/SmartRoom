import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/auth_provider.dart';
import '../state/room_provider.dart';
import 'automation_dialog.dart';
import 'manual_book_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.uid});

  final String uid;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _savingSetPoint = false;

  double _toDisplayTemp(double celsius, bool useFahrenheit) =>
      useFahrenheit ? (celsius * 9 / 5) + 32 : celsius;

  Future<void> _updateThemeMode(RoomProvider room, bool darkMode) async {
    await room.updateSettings(
      setPoint: room.setPoint,
      useFahrenheit: room.useFahrenheit,
      darkMode: darkMode,
    );
  }

  Future<void> _updateUnit(RoomProvider room, bool useFahrenheit) async {
    await room.updateSettings(
      setPoint: room.setPoint,
      useFahrenheit: useFahrenheit,
      darkMode: room.darkMode,
    );
  }

  Future<void> _editDefaultSetPoint(RoomProvider room) async {
    if (_savingSetPoint) return;

    final selectedTemp = await showModalBottomSheet<double>(
      context: context,
      showDragHandle: true,
      builder: (_) => AutomationDialog(initialTemp: room.setPoint),
    );

    if (selectedTemp == null || !mounted) return;

    setState(() => _savingSetPoint = true);
    try {
      await room.updateSettings(
        setPoint: selectedTemp,
        useFahrenheit: room.useFahrenheit,
        darkMode: room.darkMode,
      );
      await room.updateRoomSetPoint(widget.uid, selectedTemp);

      if (!mounted) return;
      final displayValue = _toDisplayTemp(selectedTemp, room.useFahrenheit)
          .toStringAsFixed(1);
      final unit = room.useFahrenheit ? '°F' : '°C';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Set Point Default disimpan ke $displayValue$unit.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan Set Point: $e')),
      );
    } finally {
      if (mounted) setState(() => _savingSetPoint = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = context.watch<RoomProvider>();
    final auth = context.read<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;
    final isDark = room.darkMode;

    final unit = room.useFahrenheit ? '°F' : '°C';
    final displaySetPoint =
        _toDisplayTemp(room.setPoint, room.useFahrenheit).toStringAsFixed(1);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _SectionCard(
          title: 'Tampilan & Satuan',
          subtitle: 'Pilih mode warna dan satuan suhu tanpa tombol geser',
          children: [
            const Text(
              'Mode Aplikasi',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _ChoiceTileButton(
                    label: 'Terang',
                    icon: Icons.light_mode_rounded,
                    selected: !isDark,
                    onTap: () => _updateThemeMode(room, false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ChoiceTileButton(
                    label: 'Gelap',
                    icon: Icons.dark_mode_rounded,
                    selected: isDark,
                    onTap: () => _updateThemeMode(room, true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Satuan Suhu',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _ChoiceTileButton(
                    label: 'Celsius (°C)',
                    icon: Icons.thermostat_rounded,
                    selected: !room.useFahrenheit,
                    onTap: () => _updateUnit(room, false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ChoiceTileButton(
                    label: 'Fahrenheit (°F)',
                    icon: Icons.device_thermostat_rounded,
                    selected: room.useFahrenheit,
                    onTap: () => _updateUnit(room, true),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Otomasi Ruangan',
          subtitle: 'Target suhu acuan saat perangkat & otomasi aktif',
          children: [
            InkWell(
              onTap: _savingSetPoint ? null : () => _editDefaultSetPoint(room),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFF14B8A6).withValues(alpha: 0.30),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F766E),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.tune_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Set Point Default',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'Ketuk untuk mengubah & simpan ke ruangan',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _savingSetPoint
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F766E),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$displaySetPoint$unit',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Panduan & Informasi',
          subtitle: 'Dokumentasi singkat penggunaan SmartRoom',
          children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: Color(0xFF0F766E),
                ),
              ),
              title: const Text(
                'Manual Book',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Panduan fitur, otomasi, dan sinkronisasi'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ManualBookPage()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () => auth.signOut(),
          style: OutlinedButton.styleFrom(
            foregroundColor: scheme.error,
            side: BorderSide(color: scheme.error.withValues(alpha: 0.45)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.logout_rounded),
          label: const Text(
            'Keluar dari Akun',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      color: isDark ? const Color(0xFF121A19) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _ChoiceTileButton extends StatelessWidget {
  const _ChoiceTileButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF0F766E);
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: selected
          ? activeColor.withValues(alpha: 0.14)
          : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? activeColor
                  : scheme.outlineVariant.withValues(alpha: 0.5),
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? activeColor : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? activeColor : scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
