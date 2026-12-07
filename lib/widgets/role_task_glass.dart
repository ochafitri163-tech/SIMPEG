import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/pengaduan_model.dart';
import '../models/pengaduan_service.dart';
import '../models/user_role.dart';
import '../screens/shared/detail_pengaduan_screen.dart';
import '../screens/shared/riwayat_pengaduan_screen.dart';
import '../screens/shared/surat_detail_pengaduan_screen.dart';
import '../services/theme_controller.dart';
import '../theme/app_colors.dart';
import 'glass_ui.dart';
import 'notification_bell.dart';

const Color _roleNavy = Color(0xFF0D2C6E);
const Color _roleAccent = Color(0xFF2E86AB);
const Color _roleRed = Color(0xFFE74C3C);

/// Adaptive scaffold backdrop color matching [GlassAtmosphere] across role screens.
Color roleGlassScaffoldBackground(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF0A101B)
        : const Color(0xFFF3F8FD);

/// Translucent glass sub-surface decoration for nested pills, tags, and banners.
BoxDecoration roleGlassSubDecoration(
  BuildContext context, {
  Color? tint,
  Color? borderColor,
  double radius = 12,
  double borderWidth = 1.0,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final Color bg = tint != null
      ? tint.withValues(alpha: isDark ? 0.16 : 0.09)
      : (isDark
          ? Colors.white.withValues(alpha: 0.06)
          : Colors.white.withValues(alpha: 0.62));
  final Color border = borderColor ??
      (tint != null
          ? tint.withValues(alpha: isDark ? 0.30 : 0.22)
          : (isDark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.88)));
  return BoxDecoration(
    color: bg,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border, width: borderWidth),
  );
}

/// Shared frosted input decoration used in role action sheets and SK forms.
InputDecoration roleGlassInputDecoration(
  BuildContext context, {
  String? labelText,
  String? hintText,
  String? errorText,
  String? prefixText,
  bool isDense = false,
  EdgeInsetsGeometry? contentPadding,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final borderSide = BorderSide(
    color: isDark
        ? Colors.white.withValues(alpha: 0.15)
        : _roleNavy.withValues(alpha: 0.15),
  );
  return InputDecoration(
    labelText: labelText,
    labelStyle: labelText != null ? const TextStyle(fontSize: 13) : null,
    hintText: hintText,
    errorText: errorText,
    prefixText: prefixText,
    isDense: isDense,
    filled: true,
    fillColor: isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.70),
    contentPadding: contentPadding,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: borderSide,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: borderSide,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _roleAccent, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _roleRed),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _roleRed, width: 1.5),
    ),
  );
}

/// Item descriptor for [RoleGlassClusterBar].
class RoleClusterChipItem<T> {
  final T value;
  final String label;
  final int count;
  final IconData icon;

  const RoleClusterChipItem({
    required this.value,
    required this.label,
    required this.count,
    required this.icon,
  });
}

/// Shared curved navy top header with frosted glass action controls for role dashboards.
class RoleGlassTopHeader extends StatelessWidget {
  final AppUser user;
  final UserRole notificationRole;
  final String title;
  final String subtitle;
  final String roleBadge;
  final bool showBackButton;
  final bool showHistoryAndTheme;
  final VoidCallback onRefresh;
  final VoidCallback? onLogout;

  const RoleGlassTopHeader({
    super.key,
    required this.user,
    required this.notificationRole,
    required this.title,
    required this.subtitle,
    required this.roleBadge,
    required this.showBackButton,
    required this.onRefresh,
    this.showHistoryAndTheme = true,
    this.onLogout,
  });

  Widget _frostedIconBox({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.18),
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _frostedIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return _frostedIconBox(
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 19),
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        isSmallScreen ? 16.0 : 20.0,
        MediaQuery.of(context).padding.top + (isSmallScreen ? 10.0 : 14.0),
        isSmallScreen ? 12.0 : 16.0,
        isSmallScreen ? 40.0 : 56.0,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_roleNavy, Color(0xFF153B8B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: _roleNavy.withValues(alpha: 0.24),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (showBackButton)
                _frostedIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Kembali',
                  onPressed: () => Navigator.maybePop(context),
                )
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Text(
                        roleBadge,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (showHistoryAndTheme) ...[
                          _frostedIconButton(
                            icon: Icons.history_rounded,
                            tooltip: 'Riwayat Pengaduan',
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    RiwayatPengaduanScreen(user: user),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          ValueListenableBuilder<ThemeMode>(
                            valueListenable:
                                ThemeController.instance.themeMode,
                            builder: (context, mode, _) {
                              final isDark = mode == ThemeMode.dark;
                              return _frostedIconButton(
                                icon: isDark
                                    ? Icons.light_mode_rounded
                                    : Icons.dark_mode_rounded,
                                tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
                                onPressed: () =>
                                    ThemeController.instance.setDark(!isDark),
                              );
                            },
                          ),
                          const SizedBox(width: 6),
                        ],
                        _frostedIconButton(
                          icon: Icons.refresh_rounded,
                          tooltip: 'Muat ulang',
                          onPressed: onRefresh,
                        ),
                        const SizedBox(width: 6),
                        _frostedIconBox(
                          child: IconTheme(
                            data: const IconThemeData(
                              color: Colors.white,
                              size: 19,
                            ),
                            child: NotificationBell(
                              role: notificationRole,
                              user: user,
                            ),
                          ),
                        ),
                        if (onLogout != null) ...[
                          const SizedBox(width: 6),
                          _frostedIconButton(
                            icon: Icons.logout_rounded,
                            tooltip: 'Keluar',
                            onPressed: onLogout!,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: isSmallScreen ? 19.5 : 22.5,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: isSmallScreen ? 12.0 : 13.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Floating frosted user profile card overlapping the header curve.
class RoleGlassProfileCard extends StatelessWidget {
  final AppUser user;
  final String roleLabel;
  final int count;
  final String countLabel;

  const RoleGlassProfileCard({
    super.key,
    required this.user,
    required this.roleLabel,
    required this.count,
    required this.countLabel,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;

    return GlassSurface(
      width: double.infinity,
      borderRadius: 20,
      blurSigma: 14,
      enableBlur: true,
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 14.0 : 18.0,
        vertical: isSmallScreen ? 12.0 : 16.0,
      ),
      child: Row(
        children: [
          Container(
            width: isSmallScreen ? 42.0 : 46.0,
            height: isSmallScreen ? 42.0 : 46.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_roleNavy, _roleAccent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.5,
              ),
              image: user.fotoUrl != null
                  ? DecorationImage(
                      image: NetworkImage(user.fotoUrl!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: user.fotoUrl != null
                ? null
                : Text(
                    user.initials,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: isSmallScreen ? 14.0 : 16.0,
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 12.5 : 14.0,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$roleLabel · ${user.jabatan}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: roleGlassSubDecoration(
              context,
              tint: _roleAccent,
              borderColor: _roleAccent.withValues(alpha: 0.25),
              radius: 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                Text(
                  countLabel,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: _roleAccent,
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

/// Frosted segmented switcher for toggling between KSPI and TPDPK views.
class RoleGlassSwitcher extends StatelessWidget {
  final int activeIndex;
  final VoidCallback onSelectFirst;
  final VoidCallback onSelectSecond;

  const RoleGlassSwitcher({
    super.key,
    required this.activeIndex,
    required this.onSelectFirst,
    required this.onSelectSecond,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inactiveColor = isDark ? const Color(0xFF7DD3FC) : _roleAccent;

    Widget tab({
      required bool active,
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              gradient: active
                  ? const LinearGradient(
                      colors: [Color(0xFF153B8B), _roleAccent],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: active ? Colors.white : inactiveColor, size: 16),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: active ? Colors.white : inactiveColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return GlassSurface(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(4),
      borderRadius: 15,
      blurSigma: 12,
      enableBlur: true,
      tintColor: _roleAccent,
      borderColor: _roleAccent.withValues(alpha: 0.24),
      child: Row(
        children: [
          tab(
            active: activeIndex == 0,
            icon: Icons.assignment_turned_in_rounded,
            label: 'Tugas KSPI',
            onTap: onSelectFirst,
          ),
          const SizedBox(width: 4),
          tab(
            active: activeIndex == 1,
            icon: Icons.fact_check_rounded,
            label: 'Tugas TPDPK',
            onTap: onSelectSecond,
          ),
        ],
      ),
    );
  }
}

/// Horizontal scrollable frosted glass filter bar shared across role dashboards.
class RoleGlassClusterBar<T> extends StatelessWidget {
  final List<RoleClusterChipItem<T>> items;
  final T selected;
  final ValueChanged<T> onSelected;

  const RoleGlassClusterBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: items.map((c) {
            final isSelected = selected == c.value;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => onSelected(c.value),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isSelected
                          ? const [Color(0xFF163D8E), _roleNavy]
                          : (isDark
                              ? [
                                  const Color(0xFF1A253A)
                                      .withValues(alpha: 0.80),
                                  const Color(0xFF121A2B)
                                      .withValues(alpha: 0.68),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.84),
                                  Colors.white.withValues(alpha: 0.64),
                                ]),
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.26)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : Colors.white.withValues(alpha: 0.92)),
                      width: 1.1,
                    ),
                    boxShadow: [
                      if (isSelected)
                        BoxShadow(
                          color: _roleNavy.withValues(alpha: 0.28),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      else
                        BoxShadow(
                          color: isDark
                              ? Colors.black.withValues(alpha: 0.20)
                              : _roleNavy.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        c.icon,
                        size: 14,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textSecondary(context),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        c.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: isSelected
                            ? BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(8),
                              )
                            : roleGlassSubDecoration(context, radius: 8),
                        child: Text(
                          '${c.count}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? Colors.white
                                : AppColors.textSecondary(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

/// Section title with optional frosted count badge.
class RoleGlassSectionTitle extends StatelessWidget {
  final String title;
  final int? count;

  const RoleGlassSectionTitle({
    super.key,
    required this.title,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: AppColors.textSecondary(context),
            ),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: roleGlassSubDecoration(
              context,
              tint: _roleAccent,
              borderColor: _roleAccent.withValues(alpha: 0.24),
              radius: 10,
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: _roleAccent,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Frosted empty state panel for role task clusters.
class RoleGlassEmptyState extends StatelessWidget {
  final String text;
  final bool compact;

  const RoleGlassEmptyState({
    super.key,
    required this.text,
    this.compact = true,
  });

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      width: double.infinity,
      borderRadius: 18,
      blurSigma: 12,
      enableBlur: true,
      padding: EdgeInsets.symmetric(
        horizontal: 18,
        vertical: compact ? 24 : 36,
      ),
      child: Column(
        children: [
          GlassIconBox(
            icon: Icons.inbox_rounded,
            color: _roleAccent,
            size: compact ? 42 : 48,
            iconSize: compact ? 22 : 26,
            borderRadius: 14,
          ),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Unified glassmorphic complaint task card used across all authorized role screens.
class RoleGlassPengaduanCard extends StatelessWidget {
  final Pengaduan pengaduan;
  final AppUser user;
  final String? statusLabel;
  final bool showTerbuktiBadge;
  final List<String> infoLines;
  final String? descriptionPreview;
  final String? highlightNote;
  final String? actionLabel;
  final IconData actionIcon;
  final VoidCallback? onAksi;

  const RoleGlassPengaduanCard({
    super.key,
    required this.pengaduan,
    required this.user,
    this.statusLabel,
    this.showTerbuktiBadge = false,
    this.infoLines = const [],
    this.descriptionPreview,
    this.highlightNote,
    this.actionLabel,
    this.actionIcon = Icons.assignment_turned_in_rounded,
    this.onAksi,
  });

  @override
  Widget build(BuildContext context) {
    final p = pengaduan;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final outlinedFg = isDark ? const Color(0xFF93C5FD) : _roleNavy;
    final outlinedBorder = isDark
        ? Colors.white.withValues(alpha: 0.24)
        : _roleNavy.withValues(alpha: 0.55);
    final outlinedBg = isDark
        ? Colors.white.withValues(alpha: 0.05)
        : Colors.white.withValues(alpha: 0.50);
    final effectiveStatus = statusLabel ?? p.status.label;
    final hasAction =
        onAksi != null && actionLabel != null && actionLabel != 'Detail';

    return GlassSurface(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      borderRadius: 18,
      blurSigma: 14,
      enableBlur: true,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 4,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    p.status.color,
                    p.status.color.withValues(alpha: 0.42),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.nomorPengaduan,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _roleAccent,
                          ),
                        ),
                      ),
                      if (showTerbuktiBadge)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: roleGlassSubDecoration(
                            context,
                            tint: _roleRed,
                            borderColor: _roleRed.withValues(alpha: 0.28),
                            radius: 7,
                          ),
                          child: const Text(
                            'Terbukti',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: _roleRed,
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: roleGlassSubDecoration(
                          context,
                          tint: p.status.color,
                          borderColor: p.status.color.withValues(alpha: 0.28),
                          radius: 8,
                        ),
                        child: Text(
                          effectiveStatus,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: p.status.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    p.judul,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  for (final line in infoLines) ...[
                    const SizedBox(height: 3),
                    Text(
                      line,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                  if (descriptionPreview != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      descriptionPreview!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                  if (highlightNote != null &&
                      highlightNote!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: roleGlassSubDecoration(
                        context,
                        tint: _roleAccent,
                        borderColor: _roleAccent.withValues(alpha: 0.24),
                        radius: 10,
                      ),
                      child: Text(
                        highlightNote!,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _roleAccent,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            final id = p.supabaseId;
                            if (id == null) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SuratDetailPengaduanScreen(
                                  user: user,
                                  pengaduanId: id,
                                  initialPengaduan: p,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.description_outlined,
                            size: 16,
                          ),
                          label: const Text(
                            'Surat',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: outlinedFg,
                            backgroundColor: outlinedBg,
                            side: BorderSide(color: outlinedBorder),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            final id = p.supabaseId;
                            if (id == null) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PengaduanDetailScreen(
                                  user: user,
                                  pengaduanId: id,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.visibility_outlined,
                            size: 16,
                          ),
                          label: const Text(
                            'Detail',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: outlinedFg,
                            backgroundColor: outlinedBg,
                            side: BorderSide(color: outlinedBorder),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (hasAction) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: onAksi,
                        icon: Icon(actionIcon, size: 16),
                        label: Text(
                          actionLabel!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _roleNavy,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
