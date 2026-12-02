import 'package:flutter/material.dart';
import '../../models/pegawai_data.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';

/// Ambil ringkasan kehadiran bulan berjalan milik pegawai yang sedang
/// login dari API Laravel lokal. Kalau belum ada data untuk
/// bulan ini, kembalikan ringkasan kosong (0/0/0) supaya UI tetap tampil
/// rapi tanpa error.
Future<AttendanceSummary> _fetchAttendanceBulanIni() async {
  final now = DateTime.now();

  const bulanList = [
    '',
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final labelBulanIni = '${bulanList[now.month]} ${now.year}';

  try {
    final res = await ApiService.getAbsensi();
    if (res['success'] == true && res['summary'] != null) {
      final s = res['summary'];
      return AttendanceSummary(
        bulanLabel: (s['bulan_label'] ?? labelBulanIni) as String,
        hadir: (s['hadir'] ?? 0) as int,
        telat: (s['telat'] ?? 0) as int,
        izin: (s['izin'] ?? 0) as int,
      );
    }
  } catch (e) {
    debugPrint('Error fetch attendance from ApiService: $e');
  }

  return AttendanceSummary(
    bulanLabel: labelBulanIni,
    hadir: 0,
    telat: 0,
    izin: 0,
  );
}

/// Halaman Absensi — ringkasan kehadiran bulan berjalan (Hadir / Telat /
/// Izin) dalam bentuk kartu statistik, mengikuti palet & pola desain
/// halaman fitur lain (FeatureScaffold + InfoCard).
class AbsensiScreen extends StatefulWidget {
  const AbsensiScreen({super.key});

  @override
  State<AbsensiScreen> createState() => _AbsensiScreenState();
}

class _AbsensiScreenState extends State<AbsensiScreen> {
  late Future<AttendanceSummary> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetchAttendanceBulanIni();
  }

  Future<void> _refresh() async {
    setState(() => _future = _fetchAttendanceBulanIni());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return FeatureScaffold(
      title: 'Absensi',
      subtitle: 'Rekap kehadiran bulan ini',
      icon: Icons.fact_check_rounded,
      child: FutureBuilder<AttendanceSummary>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: GlassSurface(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'Gagal memuat data absensi: ${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary(context),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            );
          }

          final summary = snapshot.data!;
          final totalHariKerja = summary.hadir + summary.telat + summary.izin;
          final persenHadir = totalHariKerja == 0
              ? 0
              : ((summary.hadir / totalHariKerja) * 100).round();

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                InfoCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Tingkat Kehadiran',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$persenHadir%',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: totalHariKerja == 0
                              ? 0
                              : summary.hadir / totalHariKerja,
                          minHeight: 10,
                          backgroundColor: AppColors.divider(context),
                          valueColor:
                              const AlwaysStoppedAnimation(Color(0xFF16A34A)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Hadir',
                        value: '${summary.hadir}',
                        icon: Icons.check_circle_rounded,
                        color: const Color(0xFF16A34A),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        label: 'Telat',
                        value: '${summary.telat}',
                        icon: Icons.watch_later_rounded,
                        color: const Color(0xFFD97706),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        label: 'Izin',
                        value: '${summary.izin}',
                        icon: Icons.event_busy_rounded,
                        color: FeatureScaffold.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const GlassSectionLabel('CATATAN'),
                const SizedBox(height: 10),
                InfoCard(
                  child: Row(
                    children: [
                      const GlassIconBox(
                        icon: Icons.info_outline_rounded,
                        color: FeatureScaffold.accent,
                        size: 36,
                        iconSize: 18,
                        borderRadius: 11,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          totalHariKerja == 0
                              ? 'Belum ada data absensi untuk bulan ini.'
                              : 'Data absensi harian rinci akan tampil di sini setelah '
                                  'terhubung dengan sistem presensi (mesin fingerprint/API).',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      child: Column(
        children: [
          GlassIconBox(
            icon: icon,
            color: color,
            size: 38,
            iconSize: 19,
            borderRadius: 12,
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }
}
