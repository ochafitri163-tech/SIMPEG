import 'package:flutter/material.dart';

import '../models/pegawai_data.dart';
import '../screens/pegawai/payroll_screen.dart' show formatRupiah;
import '../theme/app_colors.dart';
import 'feature_scaffold.dart';
import 'glass_ui.dart';

/// Baris rincian komponen (label di kiri, nominal di kanan) bergaya frosted glass.
class SlipComponentRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isSubtotal;
  final Color? subtotalColor;

  const SlipComponentRow({
    super.key,
    required this.label,
    required this.value,
    this.isSubtotal = false,
    this.subtotalColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedSubtotalColor =
        subtotalColor ?? (isDark ? const Color(0xFF93C5FD) : FeatureScaffold.navy);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: GlassTrailingRow(
        gap: 12,
        leading: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSubtotal ? FontWeight.w700 : FontWeight.normal,
            color: isSubtotal
                ? AppColors.textPrimary(context)
                : AppColors.textSecondary(context),
          ),
        ),
        trailing: Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSubtotal ? FontWeight.w800 : FontWeight.w600,
            color: isSubtotal
                ? resolvedSubtotalColor
                : AppColors.textPrimary(context),
          ),
        ),
      ),
    );
  }
}

/// Kartu rincian komponen Insentif Pekerjaan bergaya seragam dengan Tunjangan Pendidikan.
class InsentifRincianCard extends StatelessWidget {
  final InsentifItem item;
  final Color accentColor;

  const InsentifRincianCard({
    super.key,
    required this.item,
    this.accentColor = const Color(0xFF8E44AD),
  });

  @override
  Widget build(BuildContext context) {
    final slip = item.slip;
    final total = slip?.jumlahDiterima ?? item.jumlah;
    final insentifLines = slip?.insentifLines ?? const <MapEntry<String, int>>[];
    final potonganLines = slip?.potonganLines ?? const <MapEntry<String, int>>[];
    final jumlahInsentif = slip?.jumlahInsentif ?? item.jumlah;
    final totalPotongan = slip?.totalPotongan ?? 0;

    return InfoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (insentifLines.isNotEmpty)
            for (final entry in insentifLines)
              SlipComponentRow(
                label: entry.key,
                value: formatRupiah(entry.value),
              )
          else
            SlipComponentRow(
              label: 'Insentif Pekerjaan',
              value: formatRupiah(jumlahInsentif),
            ),
          SlipComponentRow(
            label: 'Jumlah Insentif',
            value: formatRupiah(jumlahInsentif),
            isSubtotal: true,
          ),
          const SizedBox(height: 4),
          Divider(height: 1, color: AppColors.divider(context)),
          const SizedBox(height: 4),
          if (potonganLines.isNotEmpty) ...[
            for (final entry in potonganLines)
              SlipComponentRow(
                label: entry.key,
                value: formatRupiah(entry.value),
              ),
            SlipComponentRow(
              label: 'Jumlah Potongan',
              value: '- ${formatRupiah(totalPotongan)}',
              isSubtotal: true,
            ),
          ] else
            SlipComponentRow(
              label: 'Total Potongan',
              value: formatRupiah(0),
            ),
          const SizedBox(height: 12),
          GlassHighlightRow(
            label: 'Total Diterima',
            subtitle: 'Bersih setelah potongan',
            value: formatRupiah(total),
            accentColor: accentColor,
            valueFontSize: 16.5,
          ),
        ],
      ),
    );
  }
}
