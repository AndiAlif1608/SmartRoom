import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/device_model.dart';
import '../state/auth_provider.dart';
import '../state/room_provider.dart';
import 'add_device_dialog.dart';
import 'automation_dialog.dart';
import 'event_logs_page.dart';
import 'manual_book_page.dart';
import 'settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _syncing = false;
  String? _deletingId;

  double _toDisplayTemp(double celsius, bool useFahrenheit) =>
      useFahrenheit ? (celsius * 9 / 5) + 32 : celsius;

  String _formatTemp(double celsius, bool useFahrenheit) {
    final unit = useFahrenheit ? '°F' : '°C';
    return '${_toDisplayTemp(celsius, useFahrenheit).toStringAsFixed(1)}$unit';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final room = context.watch<RoomProvider>();
    final user = auth.currentUser;
    final uid = user?.uid;

    final activeTemp = room.setPoint;
    final outdoorLabel = room.outdoorTemp != null
        ? _formatTemp(room.outdoorTemp!, room.useFahrenheit)
        : (room.weatherError != null ? 'N/A' : '--');

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('SmartRoom', style: TextStyle(fontWeight: FontWeight.w800)),
            Text(
              'Kontrol & Otomasi Ruangan',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Mode Gelap',
            icon: Icon(
              room.darkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: () => room.updateSettings(
              setPoint: room.setPoint,
              useFahrenheit: room.useFahrenheit,
              darkMode: !room.darkMode,
            ),
          ),
          IconButton(
            tooltip: 'Riwayat Kejadian',
            icon: const Icon(Icons.history_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EventLogsPage()),
              );
            },
          ),
          if (uid != null)
            IconButton(
              tooltip: 'Pengaturan',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('Pengaturan')),
                      body: SettingsPage(uid: uid),
                    ),
                  ),
                );
              },
            ),
          PopupMenuButton<String>(
            tooltip: 'Menu lainnya',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'manual') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ManualBookPage()),
                );
              } else if (value == 'logout') {
                auth.signOut();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'manual',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.menu_book_outlined),
                  title: Text('Manual Book'),
                ),
              ),
              PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.logout_rounded),
                  title: Text('Keluar'),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: uid == null
            ? null
            : () => _openAutomationSheet(context, room, uid, activeTemp),
        elevation: 3,
        icon: const Icon(Icons.tune_rounded),
        label: const Text('Set Point'),
      ),
      body: user == null || uid == null
          ? const Center(child: Text('Sesi pengguna tidak ditemukan.'))
          : RefreshIndicator(
              onRefresh: () async {
                await room.refreshOutdoorWeather();
                await _handleSync(room, uid);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  _HeroStatusCard(
                    email: user.email ?? uid,
                    targetTempLabel: _formatTemp(activeTemp, room.useFahrenheit),
                    outdoorTempLabel: outdoorLabel,
                    pendingSyncCount: room.pendingSyncCount,
                    isSyncing: _syncing,
                    onSync: () => _handleSync(room, uid),
                  ),
                  const SizedBox(height: 18),
                  StreamBuilder<List<DeviceModel>>(
                    stream: room.watchDevices(uid),
                    builder: (context, snapshot) {
                      final devices = snapshot.data ?? [];
                      final activeCount = devices.where((d) => d.isOn).length;
                      final alertCount =
                          devices.where((d) => d.status == 'alert').length;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _QuickSummaryStrip(
                            totalCount: devices.length,
                            activeCount: activeCount,
                            alertCount: alertCount,
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Perangkat Ruangan',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    _openAddDevice(context, room, uid),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Tambah'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (snapshot.connectionState ==
                              ConnectionState.waiting)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (snapshot.hasError)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  'Gagal memuat perangkat: ${snapshot.error}',
                                ),
                              ),
                            )
                          else if (devices.isEmpty)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.devices_other_rounded,
                                      size: 42,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'Belum ada perangkat terdaftar',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Path: users/$uid/devices',
                                      textAlign: TextAlign.center,
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 14),
                                    FilledButton.tonalIcon(
                                      onPressed: () =>
                                          _openAddDevice(context, room, uid),
                                      icon: const Icon(Icons.add_rounded),
                                      label: const Text('Tambah Perangkat'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            ...devices.map(
                              (device) => _DeviceCard(
                                device: device,
                                isDeleting: _deletingId == device.id,
                                valueLabel: room.useFahrenheit &&
                                        device.unit == '°C'
                                    ? _formatTemp(device.lastValue, true)
                                    : '${device.lastValue.toStringAsFixed(1)}${device.unit}',
                                onToggle: (val) =>
                                    room.toggleDevice(device, val),
                                onDelete: () => _confirmDeleteDevice(
                                  context,
                                  room,
                                  uid,
                                  device,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _confirmDeleteDevice(
    BuildContext context,
    RoomProvider room,
    String uid,
    DeviceModel device,
  ) async {
    if (_deletingId != null) return;
    final scheme = Theme.of(context).colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Perangkat'),
        content: Text(
          'Hapus "${device.name}" (${device.location}) dari ruangan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deletingId = device.id);
    try {
      await room.deleteDevice(uid, device.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Perangkat "${device.name}" dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus perangkat: $e')),
      );
    } finally {
      if (mounted) setState(() => _deletingId = null);
    }
  }

  Future<void> _openAddDevice(
    BuildContext context,
    RoomProvider room,
    String uid,
  ) async {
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
  }

  Future<void> _handleSync(RoomProvider room, String uid) async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      final count = await room.syncPendingLogs(uid);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count > 0
                ? '$count log offline berhasil disinkronkan.'
                : 'Semua log sudah tersinkron.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _openAutomationSheet(
    BuildContext context,
    RoomProvider room,
    String uid,
    double currentTemp,
  ) async {
    final result = await showModalBottomSheet<double>(
      context: context,
      showDragHandle: true,
      builder: (_) => AutomationDialog(initialTemp: currentTemp),
    );
    if (result != null) {
      await room.updateRoomSetPoint(uid, result);
    }
  }
}

class _QuickSummaryStrip extends StatelessWidget {
  const _QuickSummaryStrip({
    required this.totalCount,
    required this.activeCount,
    required this.alertCount,
  });

  final int totalCount;
  final int activeCount;
  final int alertCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: _SummaryPill(
            label: 'Total',
            value: '$totalCount',
            icon: Icons.grid_view_rounded,
            color: scheme.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryPill(
            label: 'Aktif',
            value: '$activeCount',
            icon: Icons.bolt_rounded,
            color: const Color(0xFF0D9488),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryPill(
            label: 'Alert',
            value: '$alertCount',
            icon: Icons.notifications_active_outlined,
            color: alertCount > 0 ? scheme.error : scheme.outline,
          ),
        ),
      ],
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStatusCard extends StatelessWidget {
  const _HeroStatusCard({
    required this.email,
    required this.targetTempLabel,
    required this.outdoorTempLabel,
    required this.pendingSyncCount,
    required this.isSyncing,
    required this.onSync,
  });

  final String email;
  final String targetTempLabel;
  final String outdoorTempLabel;
  final int pendingSyncCount;
  final bool isSyncing;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F766E),
            Color(0xFF115E59),
            Color(0xFF14B8A6),
          ],
          stops: [0.0, 0.58, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withValues(alpha: 0.24),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: Colors.white,
                  size: 17,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Set Point',
                  value: targetTempLabel,
                  icon: Icons.thermostat_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  label: 'Suhu Luar',
                  value: outdoorTempLabel,
                  icon: Icons.cloud_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Antrean offline: $pendingSyncCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: isSyncing ? null : onSync,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.94),
                  foregroundColor: const Color(0xFF0F766E),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                ),
                icon: isSyncing
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded, size: 18),
                label: const Text('Sinkronkan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: const Color(0xFFCCFBF1)),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFE6FFFA),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.isDeleting,
    required this.valueLabel,
    required this.onToggle,
    required this.onDelete,
  });

  final DeviceModel device;
  final bool isDeleting;
  final String valueLabel;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isAlert = device.status == 'alert';
    final isOn = device.isOn;
    final badgeColor = isAlert
        ? scheme.error
        : (isOn ? const Color(0xFF0F766E) : scheme.outline);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                isAlert
                    ? Icons.warning_amber_rounded
                    : Icons.thermostat_rounded,
                color: badgeColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          device.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          device.status.toUpperCase(),
                          style: TextStyle(
                            color: badgeColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        device.location,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          valueLabel,
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            _PowerSegmentButton(
              isOn: isOn,
              disabled: isDeleting,
              onChanged: onToggle,
            ),
            if (isDeleting)
              const Padding(
                padding: EdgeInsets.only(left: 8, right: 4),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              PopupMenuButton<String>(
                tooltip: 'Opsi perangkat',
                icon: Icon(
                  Icons.more_vert_rounded,
                  size: 19,
                  color: scheme.onSurfaceVariant,
                ),
                onSelected: (v) {
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: scheme.error,
                        ),
                        const SizedBox(width: 8),
                        Text('Hapus', style: TextStyle(color: scheme.error)),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _PowerSegmentButton extends StatelessWidget {
  const _PowerSegmentButton({
    required this.isOn,
    required this.disabled,
    required this.onChanged,
  });

  final bool isOn;
  final bool disabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    const onColor = Color(0xFF0F766E);
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegmentOption(
            label: 'ON',
            selected: isOn,
            activeColor: onColor,
            onTap: disabled || isOn ? null : () => onChanged(true),
          ),
          _SegmentOption(
            label: 'OFF',
            selected: !isOn,
            activeColor: scheme.error,
            onTap: disabled || !isOn ? null : () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: selected ? activeColor : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
              color: selected ? Colors.white : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
