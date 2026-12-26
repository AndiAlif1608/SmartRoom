import 'package:flutter/material.dart';

class ManualBookPage extends StatelessWidget {
  const ManualBookPage({super.key});

  static const List<_GuideSection> _sections = [
    _GuideSection(
      icon: Icons.sensors_rounded,
      title: 'Apa Itu SmartRoom?',
      summary:
          'Aplikasi pemantauan dan otomasi ruangan berbasis IoT untuk laboratorium atau ruang kerja.',
      bullets: [
        'Menampilkan status perangkat (AC, kipas, sensor) secara realtime lewat Firestore.',
        'Membandingkan suhu ruangan dengan suhu luar ruangan dari Open-Meteo.',
        'Menyimpan data dan antrean log secara lokal (offline-first) sebelum disinkronkan.',
      ],
    ),
    _GuideSection(
      icon: Icons.login_rounded,
      title: 'Masuk & Sesi Akun',
      summary:
          'Gunakan email dan kata sandi yang terdaftar di Firebase Authentication.',
      bullets: [
        'Pilih "Belum punya akun? Daftar" bila baru pertama kali memakai aplikasi.',
        'Setelah masuk, seluruh perangkat dan log dipisahkan per akun pengguna.',
      ],
    ),
    _GuideSection(
      icon: Icons.tune_rounded,
      title: 'Set Point & Otomasi Ruangan',
      summary:
          'Atur batas suhu target agar sistem siap merespons kondisi ruangan.',
      bullets: [
        'Tekan tombol "Set Point" di HomePage untuk menggeser target suhu (16,0°C – 32,0°C).',
        'Aktifkan atau matikan saklar pada tiap kartu perangkat untuk menguji kontrol.',
        'Tarik ke bawah (Pull-to-Refresh) untuk memperbarui suhu luar Open-Meteo.',
      ],
    ),
    _GuideSection(
      icon: Icons.history_rounded,
      title: 'Log Kejadian & Sinkronisasi',
      summary:
          'Pantau catatan saat kondisi melewati batas dan pastikan data cloud mutakhir.',
      bullets: [
        'Buka ikon Riwayat Kejadian di AppBar untuk melihat log alert.',
        'Jika ada "Antrean offline", tekan "Sinkronkan" untuk mengirim batch ke Firestore.',
      ],
    ),
    _GuideSection(
      icon: Icons.notifications_active_outlined,
      title: 'Notifikasi FCM & Pengaturan',
      summary:
          'Sesuaikan tampilan serta verifikasi penerimaan notifikasi perangkat.',
      bullets: [
        'Izinkan notifikasi saat diminta agar alert dari Firebase Console bisa diterima.',
        'Di Pengaturan, ubah Mode Gelap, satuan suhu, atau keluar dari akun.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manual Book SmartRoom'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0B4F4A),
                  Color(0xFF0F766E),
                  Color(0xFF14B8A6),
                ],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Panduan Pengguna',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Ringkasan fitur utama, alur pemantauan suhu, sinkronisasi offline, dan notifikasi SmartRoom.',
                  style: TextStyle(
                    color: Color(0xFFE6FFFA),
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ..._sections.map(
            (section) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: isDark ? const Color(0xFF121A19) : null,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F766E).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            section.icon,
                            size: 20,
                            color: const Color(0xFF0F766E),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            section.title,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      section.summary,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 10),
                    ...section.bullets.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 6, right: 8),
                              child: Icon(
                                Icons.circle,
                                size: 6,
                                color: Color(0xFF0F766E),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                item,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      height: 1.4,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideSection {
  const _GuideSection({
    required this.icon,
    required this.title,
    required this.summary,
    required this.bullets,
  });

  final IconData icon;
  final String title;
  final String summary;
  final List<String> bullets;
}
