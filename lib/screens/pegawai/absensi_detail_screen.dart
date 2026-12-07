import 'package:flutter/material.dart';
import '../../models/absensi_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/absensi_rekap_card.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';

/// Halaman Rincian Absensi per periode (mengambil rekap `SET Absensi` SIMPEG Web,
/// atau agregasi jam kedatangan/pulang harian sebagai fallback).
class AbsensiDetailScreen extends StatefulWidget {
  const AbsensiDetailScreen({super.key});

  @override
  State<AbsensiDetailScreen> createState() => _AbsensiDetailScreenState();
}

class _AbsensiDetailScreenState extends State<AbsensiDetailScreen> {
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

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;

    return FeatureScaffold(
      title: 'Absensi',
      subtitle: 'Rincian jam kedatangan',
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
          final periods = overview.rekapBulanan;
          final hasWebData = periods.any((p) => p.fromWebRekap);
          final totalTelat =
              periods.fold<int>(0, (sum, p) => sum + p.totalTelat);
          final tidakAdaTelat = totalTelat == 0;
          final hasAnyRecord =
              overview.summary.hasData || periods.any((p) => p.hadir > 0 || p.totalTelat > 0);

          final String bannerTitle;
          final String bannerSubtitle;
          if (!hasAnyRecord) {
            bannerTitle = 'Belum ada data rekap absensi';
            bannerSubtitle =
                'Rekap dari SET Absensi SIMPEG Web akan tampil di sini setelah diinput SDM';
          } else if (tidakAdaTelat) {
            bannerTitle = hasWebData
                ? 'Tidak ada keterlambatan ${periods.length} periode terakhir'
                : 'Tidak ada keterlambatan 3 bulan terakhir';
            bannerSubtitle = 'Kehadiranmu konsisten tepat waktu';
          } else {
            bannerTitle = hasWebData
                ? 'Ada catatan absensi pada ${periods.length} periode'
                : 'Ada keterlambatan dalam 3 bulan terakhir';
            bannerSubtitle = hasWebData
                ? 'Total $totalTelat kali catatan terlambat / pulang cepat / no in-out'
                : 'Total $totalTelat hari tercatat terlambat masuk';
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: EdgeInsets.all(isSmallScreen ? 16.0 : 20.0),
              children: [
                _StatusBanner(
                  positif: tidakAdaTelat,
                  title: bannerTitle,
                  subtitle: bannerSubtitle,
                ),
                const SizedBox(height: 22),
                const GlassSectionLabel('RINCIAN JAM KEDATANGAN PER PERIODE'),
                const SizedBox(height: 12),
                for (final periode in periods) ...[
                  AbsensiRekapCard(data: periode, isSmallScreen: isSmallScreen),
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