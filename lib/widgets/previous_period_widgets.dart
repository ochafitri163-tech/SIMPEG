import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'feature_scaffold.dart';
import 'glass_ui.dart';

/// Tombol sekunder di bagian paling bawah layar untuk membuka halaman periode
/// sebelumnya agar layar utama tetap ringkas menampilkan periode terbaru saja.
class PreviousPeriodButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final Color accentColor;

  const PreviousPeriodButton({
    super.key,
    required this.onPressed,
    this.label = 'Lihat Periode Sebelumnya',
    this.accentColor = FeatureScaffold.navy,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? const Color(0xFF93C5FD) : accentColor;

    return GlassSurface(
      borderRadius: 15,
      blurSigma: 12,
      borderColor: fg.withValues(alpha: isDark ? 0.34 : 0.24),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(15),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_rounded, size: 19, color: fg),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, size: 19, color: fg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bar pemilih periode horizontal agar periode sebelumnya bisa ditinjau
/// satu per satu per periode.
class PeriodSelectorStrip extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color accentColor;

  const PeriodSelectorStrip({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.accentColor = FeatureScaffold.navy,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onSelected(i),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: i == selectedIndex
                        ? accentColor
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.white.withValues(alpha: 0.78)),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: i == selectedIndex
                          ? Colors.white.withValues(alpha: 0.28)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.16)
                              : accentColor.withValues(alpha: 0.22)),
                    ),
                    boxShadow: i == selectedIndex
                        ? [
                            BoxShadow(
                              color: accentColor.withValues(alpha: 0.24),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: i == selectedIndex
                          ? Colors.white
                          : AppColors.textPrimary(context),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
