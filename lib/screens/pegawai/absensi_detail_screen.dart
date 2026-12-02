import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';

/// ==========================================================================
/// MODEL
/// ==========================================================================

/// Rekap bucket jam kedatangan untuk satu bulan.
class MonthlyArrivalBucket {
  final String label; // contoh: "Juni 2026"
  final int year;
  final int month;
  final int bucket0731_0800; // hadir tepat waktu
  final int bucket0801_0830;
  final int bucket0831_0900;
  final int bucketAfter0901; // telat
  final int pulangSebelum1600;

  MonthlyArrivalBucket({
    required this.label,
    required this.year,
    required this.month,
    required this.bucket0731_0800,
    required this.bucket0801_0830,
    required this.bucket0831_0900,
    required this.bucketAfter0901,
    required this.pulangSebelum1600,
  });

  /// Total hari yang tercatat telat (dipakai buat cek "tidak ada
  /// keterlambatan").
  int get totalTelat => bucketAfter0901;

  factory MonthlyArrivalBucket.empty(String label, int year, int month) {
    return MonthlyArrivalBucket(
      label: label,
      year: year,
      month: month,
      bucket0731_0800: 0,
      bucket0801_0830: 0,
      bucket0831_0900: 0,
      bucketAfter0901: 0,
      pulangSebelum1600: 0,
    );
  }
}

const _bulanList = [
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

/// ==========================================================================
/// FETCH LOGIC
/// ==========================================================================
///
/// Mengambil riwayat absensi pegawai dari API backend Laravel (tabel absensi_harian).
Future<List<MonthlyArrivalBucket>> fetchRincianAbsensi3Bulan() async {
  final now = DateTime.now();

  // Susun 3 periode bulan terakhir (bulan berjalan + 2 bulan sebelumnya),
  // urutan terbaru dulu, sesuai tampilan di gambar.
  final periods = List.generate(3, (i) {
    final d = DateTime(now.year, now.month - i, 1);
    return _MonthKey(d.year, d.month);
  });

  List<Map<String, dynamic>> rows = [];
  try {
    final res = await ApiService.getAbsensi();
    if (res['success'] == true && res['data'] is List) {
      rows = List<Map<String, dynamic>>.from(
          (res['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)));
    }
  } catch (_) {
    // Kalau query gagal, tampilkan rekap kosong supaya UI tetap rapi tanpa crash.
    rows = [];
  }

  // Siapkan map kosong untuk tiap periode.
  final Map<String, MonthlyArrivalBucket> result = {
    for (final p in periods)
      '${p.year}-${p.month}':
          MonthlyArrivalBucket.empty('${_bulanList[p.month]} ${p.year}', p.year, p.month)
  };

  for (final row in rows) {
    final tanggalRaw = row['tanggal'];
    if (tanggalRaw == null) continue;
    final tanggal = DateTime.tryParse(tanggalRaw.toString());
    if (tanggal == null) continue;

    final key = '${tanggal.year}-${tanggal.month}';
    final current = result[key];
    if (current == null) continue; // di luar 3 periode yang diminta

    final jamMasuk = _parseJam(row['jam_masuk']);
    final jamPulang = _parseJam(row['jam_pulang']);

    int b0731_0800 = current.bucket0731_0800;
    int b0801_0830 = current.bucket0801_0830;
    int b0831_0900 = current.bucket0831_0900;
    int bAfter0901 = current.bucketAfter0901;
    int pulangAwal = current.pulangSebelum1600;

    if (jamMasuk != null) {
      final menit = jamMasuk.hour * 60 + jamMasuk.minute;
      if (menit <= 8 * 60) {
        // <= 08.00 (mencakup 07.31–08.00)
        b0731_0800++;
      } else if (menit <= 8 * 60 + 30) {
        b0801_0830++;
      } else if (menit <= 9 * 60) {
        b0831_0900++;
      } else {
        bAfter0901++;
      }
    }

    if (jamPulang != null) {
      final menit = jamPulang.hour * 60 + jamPulang.minute;
      if (menit < 16 * 60) {
        pulangAwal++;
      }
    }

    result[key] = MonthlyArrivalBucket(
      label: current.label,
      year: current.year,
      month: current.month,
      bucket0731_0800: b0731_0800,
      bucket0801_0830: b0801_0830,
      bucket0831_0900: b0831_0900,
      bucketAfter0901: bAfter0901,
      pulangSebelum1600: pulangAwal,
    );
  }

  return periods.map((p) => result['${p.year}-${p.month}']!).toList();
}

class _MonthKey {
  final int year;
  final int month;
  _MonthKey(int rawYear, int rawMonth) : year = _fixYear(rawYear, rawMonth), month = _fixMonth(rawMonth);

  static int _fixMonth(int m) {
    var mm = m;
    while (mm <= 0) {
      mm += 12;
    }
    while (mm > 12) {
      mm -= 12;
    }
    return mm;
  }

  static int _fixYear(int y, int m) {
    if (m <= 0) return y - 1;
    if (m > 12) return y + 1;
    return y;
  }
}

DateTime? _parseJam(dynamic raw) {
  if (raw == null) return null;
  final s = raw.toString();
  // Dukung format "HH:mm:ss" atau "HH:mm"
  final parts = s.split(':');
  if (parts.length < 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  return DateTime(2000, 1, 1, h, m);
}

/// ==========================================================================
/// SCREEN
/// ==========================================================================

class AbsensiDetailScreen extends StatefulWidget {
  const AbsensiDetailScreen({super.key});

  @override
  State<AbsensiDetailScreen> createState() => _AbsensiDetailScreenState();
}

class _AbsensiDetailScreenState extends State<AbsensiDetailScreen> {
  late Future<List<MonthlyArrivalBucket>> _future;

  @override
  void initState() {
    super.initState();
    _future = fetchRincianAbsensi3Bulan();
  }

  Future<void> _refresh() async {
    setState(() => _future = fetchRincianAbsensi3Bulan());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;

    return FeatureScaffold(
      title: 'Absensi',
      subtitle: 'Rincian jam kedatangan',
      icon: Icons.fact_check_rounded,
      child: FutureBuilder<List<MonthlyArrivalBucket>>(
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

          final periods = snapshot.data!;
          final totalTelat3Bulan =
              periods.fold<int>(0, (sum, p) => sum + p.totalTelat);
          final tidakAdaTelat = totalTelat3Bulan == 0;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: EdgeInsets.all(isSmallScreen ? 16.0 : 20.0),
              children: [
                _StatusBanner(
                  positif: tidakAdaTelat,
                  title: tidakAdaTelat
                      ? 'Tidak ada keterlambatan 3 bulan terakhir'
                      : 'Ada keterlambatan dalam 3 bulan terakhir',
                  subtitle: tidakAdaTelat
                      ? 'Kehadiranmu konsisten tepat waktu'
                      : 'Total $totalTelat3Bulan hari tercatat masuk setelah 09.01',
                ),
                const SizedBox(height: 22),
                const GlassSectionLabel('RINCIAN JAM KEDATANGAN PER PERIODE'),
                const SizedBox(height: 12),
                for (final periode in periods) ...[
                  _PeriodeCard(data: periode, isSmallScreen: isSmallScreen),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final bool positif;
  final String title;
  final String subtitle;

  const _StatusBanner({
    required this.positif,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final color = positif ? const Color(0xFF16A34A) : const Color(0xFFD97706);
    final isSmallScreen = MediaQuery.of(context).size.width < 400;
    return GlassSurface(
      tintColor: color,
      borderRadius: 18,
      blurSigma: 14,
      padding: EdgeInsets.all(isSmallScreen ? 14.0 : 16.0),
      child: Row(
        children: [
          GlassIconBox(
            icon: positif ? Icons.check_rounded : Icons.priority_high_rounded,
            color: color,
            size: isSmallScreen ? 38.0 : 42.0,
            iconSize: isSmallScreen ? 20.0 : 22.0,
            borderRadius: 13,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.textPrimary(context),
                    fontWeight: FontWeight.w800,
                    fontSize: isSmallScreen ? 13.0 : 14.0,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.textSecondary(context),
                    fontSize: isSmallScreen ? 11.5 : 12.0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodeCard extends StatelessWidget {
  final MonthlyArrivalBucket data;
  final bool isSmallScreen;

  const _PeriodeCard({required this.data, this.isSmallScreen = false});

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      padding: EdgeInsets.all(isSmallScreen ? 14.0 : 16.0),
      borderRadius: 18,
      blurSigma: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.label,
            style: TextStyle(
              fontSize: isSmallScreen ? 13.5 : 15.0,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary(context),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GlassMetricTile(
                  label: '07.31 – 08.00',
                  value: '${data.bucket0731_0800} hr',
                  color: const Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassMetricTile(
                  label: '08.01 – 08.30',
                  value: '${data.bucket0801_0830} hr',
                  color: const Color(0xFF16A34A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GlassMetricTile(
                  label: '08.31 – 09.00',
                  value: '${data.bucket0831_0900} hr',
                  color: const Color(0xFFD97706),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassMetricTile(
                  label: '> 09.01',
                  value: '${data.bucketAfter0901} hr',
                  color: const Color(0xFFDC2626),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: GlassMetricTile(
              label: 'Pulang Sblm 16.00',
              value: '${data.pulangSebelum1600} hr',
              color: const Color(0xFF0284C7),
            ),
          ),
        ],
      ),
    );
  }
}