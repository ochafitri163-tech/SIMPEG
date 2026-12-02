import 'dart:ui';

import 'package:flutter/material.dart';
import '../services/theme_controller.dart';
import 'glass_ui.dart';

class FeatureScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  static const Color navy = Color(0xFF0D2C6E);
  static const Color accent = Color(0xFF2E86AB);

  const FeatureScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UiVersion>(
      valueListenable: ThemeController.instance.uiVersion,
      builder: (context, version, _) {
        final isV2 = version == UiVersion.v2;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Scaffold(
          backgroundColor:
              isDark ? const Color(0xFF0A101B) : const Color(0xFFF3F8FD),
          body: GlassAtmosphere(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: navy,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(isV2 ? 30 : 26),
                      bottomRight: Radius.circular(isV2 ? 30 : 26),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: navy.withValues(alpha: isDark ? 0.45 : 0.22),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.only(
                      top:
                          MediaQuery.of(context).padding.top + (isV2 ? 14 : 12),
                      left: 18,
                      right: 18,
                      bottom: isV2 ? 22 : 18,
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Material(
                              color: Colors.white.withValues(alpha: 0.14),
                              child: InkWell(
                                onTap: () => Navigator.pop(context),
                                borderRadius: BorderRadius.circular(13),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.24),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.arrow_back_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: isV2 ? 42 : 38,
                          height: isV2 ? 42 : 38,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                          ),
                          child: Icon(
                            icon,
                            color: Colors.white,
                            size: isV2 ? 21 : 19,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isV2 ? 18 : 17,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: isV2 ? 0.2 : 0,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.84),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w400,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (trailing != null) ...[
                          const SizedBox(width: 8),
                          trailing!,
                        ],
                      ],
                    ),
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Badge status kecil berwarna bergaya frosted glass (mis. "Sudah Dibayar",
/// "Diproses").
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const StatusBadge({super.key, required this.label, required this.color});

  factory StatusBadge.auto(String label) {
    Color color;
    final lower = label.toLowerCase();
    if (lower.contains('selesai') ||
        lower.contains('dibayar') ||
        lower.contains('cair')) {
      color = const Color(0xFF16A34A);
    } else if (lower.contains('proses')) {
      color = const Color(0xFFD97706);
    } else if (lower.contains('baru')) {
      color = const Color(0xFF0284C7);
    } else if (lower.contains('berat')) {
      color = const Color(0xFFDC2626);
    } else if (lower.contains('sedang')) {
      color = const Color(0xFFD97706);
    } else if (lower.contains('ringan')) {
      color = const Color(0xFFEAB308);
    } else {
      color = const Color(0xFF64748B);
    }
    return StatusBadge(label: label, color: color);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.40 : 0.26),
          width: 1,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// Kartu frosted glass dasar dipakai berulang di halaman fitur.
class InfoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const InfoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      width: double.infinity,
      padding: padding,
      borderRadius: 18,
      blurSigma: 14,
      child: child,
    );
  }
}

/// Baris label-nilai sederhana dipakai di dalam InfoCard.
class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF546881),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: isDark
                    ? const Color(0xFFF1F5F9)
                    : const Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tampilan kosong seragam saat daftar data belum ada isinya.
class EmptyState extends StatelessWidget {
  final String message;
  final IconData icon;

  const EmptyState({
    super.key,
    required this.message,
    this.icon = Icons.inbox_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: GlassSurface(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
        borderRadius: 20,
        blurSigma: 14,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassIconBox(
              icon: icon,
              color: const Color(0xFF2E86AB),
              size: 54,
              iconSize: 26,
              borderRadius: 16,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF546881),
              ),
            ),
          ],
        ),
      ),
    );
  }
}