import 'dart:async';
import 'package:flutter/material.dart';

import '../models/weather_report_model.dart';
import '../services/weather_api_service.dart';

class WeatherStatusCard extends StatefulWidget {
  const WeatherStatusCard({
    super.key,
    required this.apiService,
    required this.setPoint,
  });

  final WeatherApiService apiService;
  final double setPoint;

  @override
  State<WeatherStatusCard> createState() => _WeatherStatusCardState();
}

class _WeatherStatusCardState extends State<WeatherStatusCard> {
  late Future<WeatherReportModel?> _future;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<WeatherReportModel?> _load() async {
    return widget.apiService.fetchOutdoorReport();
  }

  void _reload() {
    setState(() => _future = _load());
  }

  Future<void> _publish(WeatherReportModel report) async {
    setState(() => _sending = true);
    try {
      final ok = await widget.apiService.publishTelemetryReport(report);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Laporan telemetri berhasil dikirim (POST).'
                : 'Gagal mengirim laporan telemetri.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WeatherReportModel?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Memuat data cuaca Open-Meteo...'),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          final isTimeout = snapshot.error is TimeoutException;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isTimeout
                        ? 'Permintaan API melewati batas waktu (timeout).'
                        : 'Gagal memuat data API: ${snapshot.error}',
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final report = snapshot.data;
        if (report == null) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Data cuaca kosong.'),
                  TextButton(onPressed: _reload, child: const Text('Muat Ulang')),
                ],
              ),
            ),
          );
        }

        final diff = report.temperatureC - widget.setPoint;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selisih luar vs set point: ${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)}°C',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _sending ? null : () => _publish(report),
                      icon: const Icon(Icons.upload_rounded, size: 18),
                      label: Text(_sending ? 'Mengirim...' : 'Kirim POST'),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Refresh GET',
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
