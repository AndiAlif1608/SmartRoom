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

  String? _buildDeltaLabel(
    double? outdoorTemp,
    double setPoint,
    bool useFahrenheit,
  ) {
    if (outdoorTemp == null) return null;
    final outdoorDisp = _toDisplayTemp(outdoorTemp, useFahrenheit);
    final setPointDisp = _toDisplayTemp(setPoint, useFahrenheit);
    final diff = outdoorDisp - setPointDisp;
    final sign = diff >= 0 ? '+' : '';
    final unit = useFahrenheit ? '°F' : '°C';
    return 'Luar $sign${diff.toStringAsFixed(1)}$unit vs target';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final room = context.watch<RoomProvider>();
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = auth.currentUser;
    final uid = user?.uid;

    final activeTemp = room.setPoint;
    final outdoorLabel = room.outdoorTemp != null
        ? _formatTemp(room.outdoorTemp!, room.useFahrenheit)
        : (room.weatherError != null ? 'N/A' : '--');
    final deltaLabel = _buildDeltaLabel(
      room.outdoorTemp,
      activeTemp,
      room.useFahrenheit,
    );

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0A1110) : const Color(0xFFF2F7F6),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SmartRoom',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
            ),
            Text(
              'Kontrol & Otomasi Ruangan',
              style: TextStyle(
                fontSize: 11.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          _AppBarActionCapsule(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Mode Gelap',
                icon: Icon(
                  room.darkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                  size: 19,
                ),
                onPressed: () => room.updateSettings(
                  setPoint: room.setPoint,
                  useFahrenheit: room.useFahrenheit,
                  darkMode: !room.darkMode,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Riwayat Kejadian',
                icon: const Icon(Icons.history_rounded, size: 20),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const EventLogsPage()),
                ),
              ),
              if (uid != null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Pengaturan',
                  icon: const Icon(Icons.tune_rounded, size: 19),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Pengaturan')),
                        body: SettingsPage(uid: uid),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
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
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F766E).withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
          highlightElevation: 0,
          onPressed: uid == null
              ? null
              : () => _openAutomationSheet(context, room, uid, activeTemp),
          icon: const Icon(Icons.tune_rounded, size: 20),
          label: const Text(
            'Set Point',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
      body: user == null || uid == null
          ? const Center(child: Text('Sesi pengguna tidak ditemukan.'))
          : RefreshIndicator(
              color: const Color(0xFF0F766E),
              onRefresh: () async {
                await room.refreshOutdoorWeather();
                await _handleSync(room, uid);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 104),
                children: [
                  _HeroStatusCard(
                    email: user.email ?? uid,
                    targetTempLabel: _formatTemp(activeTemp, room.useFahrenheit),
                    outdoorTempLabel: outdoorLabel,
                    deltaLabel: deltaLabel,
                    pendingSyncCount: room.pendingSyncCount,
                    isSyncing: _syncing,
                    onSync: () => _handleSync(room, uid),
                  ),
                  const SizedBox(height: 16),
                  StreamBuilder<List<DeviceModel>>(
                    stream: room.watchDevices(uid),
                    builder: (context, snapshot) {
                      final devices = List<DeviceModel>.from(
                        snapshot.data ?? [],
                      )..sort((a, b) {
                          final nameCmp = a.name
                              .toLowerCase()
                              .compareTo(b.name.toLowerCase());
                          return nameCmp != 0 ? nameCmp : a.id.compareTo(b.id);
                        });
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
                          const SizedBox(height: 22),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Perangkat Ruangan',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                        ),
                                  ),
                                  Text(
                                    'Urutan tetap per nama • kontrol instan',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () =>
                                    _openAddDevice(context, room, uid),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F766E)
                                      .withValues(alpha: isDark ? 0.24 : 0.12),
                                  foregroundColor: isDark
                                      ? const Color(0xFF99F6E4)
                                      : const Color(0xFF0F766E),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text(
                                  'Tambah',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (snapshot.connectionState ==
                              ConnectionState.waiting)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 36),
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
                            _EmptyDevicesCard(
                              uid: uid,
                              onAdd: () => _openAddDevice(context, room, uid),
                            )
                          else
                            ...devices.map(
                              (device) => _DeviceCard(
                                key: ValueKey(device.id),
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

class _AppBarActionCapsule extends StatelessWidget {
  const _AppBarActionCapsule({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _HeroStatusCard extends StatelessWidget {
  const _HeroStatusCard({
    required this.email,
    required this.targetTempLabel,
    required this.outdoorTempLabel,
    required this.deltaLabel,
    required this.pendingSyncCount,
    required this.isSyncing,
    required this.onSync,
  });

  final String email;
  final String targetTempLabel;
  final String outdoorTempLabel;
  final String? deltaLabel;
  final int pendingSyncCount;
  final bool isSyncing;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF093F3B),
            Color(0xFF0F766E),
            Color(0xFF14B8A6),
          ],
          stops: [0.0, 0.56, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: [
            Positioned(
              right: -34,
              top: -34,
              child: Container(
                width: 148,
                height: 148,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.09),
                ),
              ),
            ),
            Positioned(
              left: -40,
              bottom: -48,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.08),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 7,
                              color: Color(0xFF99F6E4),
                            ),
                            SizedBox(width: 5),
                            Text(
                              'LIVE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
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
                          icon: Icons.cloud_queue_rounded,
                        ),
                      ),
                    ],
                  ),
                  if (deltaLabel != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      deltaLabel!,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.cloud_done_outlined,
                              size: 14,
                              color: Color(0xFFCCFBF1),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Antrean offline: $pendingSyncCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: isSyncing ? null : onSync,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F766E),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: isSyncing
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF0F766E),
                                ),
                              )
                            : const Icon(Icons.sync_rounded, size: 17),
                        label: const Text(
                          'Sinkronkan',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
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
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: const Color(0xFFCCFBF1)),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFE6FFFA),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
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
            color: const Color(0xFF0F766E),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryPill(
            label: 'Aktif',
            value: '$activeCount',
            icon: Icons.bolt_rounded,
            color: const Color(0xFF0D9488),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryPill(
            label: 'Alert',
            value: '$alertCount',
            icon: Icons.notifications_active_rounded,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF121C1B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.35 : 0.20),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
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

class _EmptyDevicesCard extends StatelessWidget {
  const _EmptyDevicesCard({required this.uid, required this.onAdd});

  final String uid;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF121C1B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFF0F766E).withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFF0F766E).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.devices_other_rounded,
              size: 28,
              color: Color(0xFF0F766E),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Belum ada perangkat terdaftar',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
          ),
          const SizedBox(height: 4),
          Text(
            'Path: users/$uid/devices',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAdd,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Tambah Perangkat'),
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    super.key,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAlert = device.status == 'alert';
    final isOn = device.isOn;
    final accent = isAlert
        ? scheme.error
        : (isOn ? const Color(0xFF0F766E) : scheme.outline);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF121C1B) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isOn
              ? const Color(0xFF14B8A6).withValues(alpha: 0.45)
              : scheme.outlineVariant.withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: isOn && !isAlert
                      ? const LinearGradient(
                          colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
                        )
                      : null,
                  color: isOn && !isAlert
                      ? null
                      : accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  isAlert
                      ? Icons.warning_amber_rounded
                      : Icons.thermostat_rounded,
                  color: isOn && !isAlert ? Colors.white : accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      device.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  device.status.toUpperCase(),
                  style: TextStyle(
                    color: accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              if (isDeleting)
                const Padding(
                  padding: EdgeInsets.only(left: 10),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  tooltip: 'Opsi perangkat',
                  icon: Icon(
                    Icons.more_vert_rounded,
                    size: 20,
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
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.speed_rounded,
                      size: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      valueLabel,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              _PowerSegmentButton(
                isOn: isOn,
                disabled: isDeleting,
                onChanged: onToggle,
              ),
            ],
          ),
        ],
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
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(13),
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
      borderRadius: BorderRadius.circular(10.5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.5),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: selected ? Colors.white : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
