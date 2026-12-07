import 'package:flutter/material.dart';
import '../../models/absensi_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/absensi_rekap_card.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';
import 'absensi_detail_screen.dart';

/// Halaman Absensi — ringkasan kehadiran periode terbaru (Hadir / Telat /
/// Izin) serta rincian SET Absensi SIMPEG Web bila tersedia.
class AbsensiScreen extends StatefulWidget {
  const AbsensiScreen({super.key});

  @override
  State<AbsensiScreen> createState() => _AbsensiScreenState();
}

class _AbsensiScreenState extends State<AbsensiScreen> {
  late Future<AbsensiOverview> _future;

  @override
  void initState() {
    super.initState();
    _future = AbsensiService.fetchOverview();
  }

  Future<void> _refresh() async {
    setState(() => _future = AbsensiService.fetchOverview());
    await _future;
  }

  void _openRincianPeriode() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AbsensiDetailScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return FeatureScaffold(
      title: 'Absensi',
      subtitle: 'Rekap kehadiran terbaru',
      icon: Icons.fact_check_rounded,
      child: FutureBuilder<AbsensiOverview>(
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

          final overview = snapshot.data!;
          final summary = overview.summary;
          final webPeriods =
              overview.rekapBulanan.where((r) => r.fromWebRekap).toList();
          final persenHadir = summary.persentaseKehadiran;
          final hasRecord = summary.hasData || summary.totalCatatan > 0;

          final String catatanText;
          if (!hasRecord) {
            catatanText =
                'Belum ada data absensi untuk periode ${summary.bulanLabel}.';
          } else if (summary.isWebRekap) {
            catatanText =
                'Data kehadiran diambil langsung dari rekap SET Absensi SIMPEG Web periode ${summary.bulanLabel}.';
          } else {
            catatanText =
                'Data kehadiran dihitung dari catatan presensi harian periode ${summary.bulanLabel}.';
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tingkat Kehadiran',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  summary.hariKerja > 0
                                      ? '${summary.bulanLabel} · ${summary.hadir}/${summary.hariKerja} hari kerja'
                                      : 'Periode: ${summary.bulanLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$persenHadir%',
                            style: TextStyle(
                              fontSize: 16,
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
                          value: summary.rasioKehadiran,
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
                if (webPeriods.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  const GlassSectionLabel('RINCIAN SET ABSENSI TERBARU'),
                  const SizedBox(height: 10),
                  AbsensiRekapCard(
                    data: webPeriods.first,
                    isSmallScreen: isSmallScreen,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _openRincianPeriode,
                      icon: const Icon(Icons.history_rounded, size: 17),
                      label: Text(
                        webPeriods.length > 1
                            ? 'Lihat Semua Periode (${webPeriods.length})'
                            : 'Lihat Rincian per Periode',
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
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
                          catatanText,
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
