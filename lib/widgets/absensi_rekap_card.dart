import 'package:flutter/material.dart';
import '../models/absensi_service.dart';
import '../theme/app_colors.dart';
import 'glass_ui.dart';

/// Kartu kaca rincian kehadiran satu periode bulan (jam kedatangan, pulang cepat,
/// no in-out, dan apel hari besar sesuai format `SET Absensi` SIMPEG Web).
class AbsensiRekapCard extends StatelessWidget {
  final AbsensiRekapBulanan data;
  final bool isSmallScreen;

  const AbsensiRekapCard({
    super.key,
    required this.data,
    this.isSmallScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final labelTerlambatPertama =
        data.fromWebRekap ? '07.30 – 08.00' : '07.31 – 08.00';

    return GlassSurface(
      padding: EdgeInsets.all(isSmallScreen ? 14.0 : 16.0),
      borderRadius: 18,
      blurSigma: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassTrailingRow(
            gap: 10,
            maxTrailingFraction: 0.56,
            leading: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 13.5 : 15.0,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                if (data.tglRekapAbsen != null &&
                    data.tglRekapAbsen!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Rekap: ${data.tglRekapAbsen}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ],
            ),
            trailing: data.fromWebRekap
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MiniStatPill(
                        label: 'Hadir ${data.hadir} hr',
                        color: const Color(0xFF16A34A),
                        isDark: isDark,
                      ),
                      if (data.izin > 0) ...[
                        const SizedBox(width: 6),
                        _MiniStatPill(
                          label: 'Izin ${data.izin} hr',
                          color: const Color(0xFF0284C7),
                          isDark: isDark,
                        ),
                      ],
                    ],
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GlassMetricTile(
                  label: labelTerlambatPertama,
                  value: '${data.bucket0730_0800} hr',
                  color: data.fromWebRekap && data.bucket0730_0800 > 0
                      ? const Color(0xFF0284C7)
                      : const Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassMetricTile(
                  label: '08.01 – 08.30',
                  value: '${data.bucket0801_0830} hr',
                  color: data.bucket0801_0830 > 0
                      ? const Color(0xFFD97706)
                      : const Color(0xFF16A34A),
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
                  label: '> 09.00',
                  value: '${data.bucketAfter0900} hr',
                  color: const Color(0xFFDC2626),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GlassMetricTile(
                  label: 'Pulang Sblm 16.00',
                  value: '${data.pulangSebelum1600} hr',
                  color: const Color(0xFF0284C7),
                ),
              ),
              if (data.fromWebRekap || data.noInOut > 0) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: GlassMetricTile(
                    label: 'No In - Out',
                    value: '${data.noInOut} hr',
                    color: const Color(0xFFDC2626),
                  ),
                ),
              ],
            ],
          ),
          if (data.fromWebRekap || data.apelHariBesar > 0) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: GlassMetricTile(
                label: 'Apel Hari Besar',
                value: '${data.apelHariBesar} hr',
                color: const Color(0xFF16A34A),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniStatPill extends StatelessWidget {
  final String label;
  final Color color;
  final bool isDark;

  const _MiniStatPill({
    required this.label,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.36 : 0.26),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
