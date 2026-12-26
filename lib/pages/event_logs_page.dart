import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/event_log_model.dart';
import '../state/auth_provider.dart';
import '../state/room_provider.dart';

class EventLogsPage extends StatelessWidget {
  const EventLogsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().currentUser?.uid;
    final room = context.watch<RoomProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Log Kejadian')),
      body: uid == null
          ? const Center(child: Text('Silakan masuk terlebih dahulu.'))
          : StreamBuilder<List<EventLogModel>>(
              stream: room.watchEventLogs(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error log: ${snapshot.error}'));
                }

                final logs = snapshot.data ?? [];
                if (logs.isEmpty) {
                  return const Center(
                    child: Text('Belum ada catatan kejadian.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: logs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final log = logs[index];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: log.isSynced
                              ? scheme.primaryContainer
                              : scheme.secondaryContainer,
                          child: Icon(
                            log.isSynced
                                ? Icons.cloud_done_rounded
                                : Icons.cloud_off_rounded,
                            color: log.isSynced
                                ? scheme.onPrimaryContainer
                                : scheme.onSecondaryContainer,
                          ),
                        ),
                        title: Text(
                          log.message,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${log.deviceName} • ${log.recordedValue.toStringAsFixed(1)}°C (set ${log.setPoint.toStringAsFixed(1)}°C)',
                        ),
                        trailing: Text(
                          log.isSynced ? 'Synced' : 'Offline',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: log.isSynced
                                ? scheme.primary
                                : scheme.tertiary,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
