import 'dart:ui';

import 'package:flutter/material.dart';
import '../../login_screen.dart';
import '../../models/user_role.dart';
import '../../services/api_service.dart';
import '../../services/theme_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glass_ui.dart';
import 'absensi_screen.dart';
import 'cv_screen.dart';
import 'dokumen_resmi_screen.dart';
import 'golongan_screen.dart';
import 'prestasi_screen.dart';
import 'keluarga_screen.dart';
import 'pendidikan_screen.dart';
import 'pengajuan_cuti_screen.dart';
import 'pengaturan_screen.dart';
import 'prestasi_sanksi_screen.dart';

/// Halaman "Profil" versi menu-list — dibuka saat avatar bulat & nama di
/// header dashboard (tombol "B") diketuk. Menampilkan kartu identitas
/// pegawai di atas, lalu daftar menu pintasan (Golongan, Absensi,
/// Pendidikan, Keluarga, Prestasi & Sanksi, Pengaturan), dan tombol
/// Keluar di paling bawah.
///
/// BEDA dengan [ProfileDetailScreen] (tampilan tab "Profil" di bottom
/// navigation bar dengan kartu Data Pribadi & Kepegawaian lengkap).
class ProfileScreen extends StatelessWidget {
  final AppUser user;
  const ProfileScreen({super.key, required this.user});

  static const Color navy = Color(0xFF0D2C6E);
  static const Color accent = Color(0xFF2E86AB);
  static const Color labelDark = Color(0xFF1B2733);
  static const Color hintGrey = Color(0xFF9AA5B1);
  static const Color danger = Color(0xFFE74C3C);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSmallScreen = screenWidth < 400;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0A101B) : const Color(0xFFF2F7FC),
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          const Positioned.fill(
            child: RepaintBoundary(
              child: IgnorePointer(
                child: GlassAtmosphereBackground(),
              ),
            ),
          ),
          ListView(
            padding: EdgeInsets.zero,
            physics: const BouncingScrollPhysics(),
            children: [
              _buildHeader(context, isSmallScreen),
              Transform.translate(
                offset: const Offset(0, -28),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildIdentityCard(context, isSmallScreen),
                      const SizedBox(height: 22),
                      const _SectionLabel('INFORMASI SAYA'),
                      const SizedBox(height: 10),
                      _MenuCard(
                        children: [
                          _MenuTile(
                            icon: Icons.workspace_premium_rounded,
                            iconColor: accent,
                            title: 'Golongan & Jenjang Karier',
                            subtitle: user.golongan,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => GolonganScreen(user: user)),
                            ),
                            isFirst: true,
                            isSmallScreen: isSmallScreen,
                          ),
                          const _TileDivider(),
                          _MenuTile(
                            icon: Icons.fact_check_rounded,
                            iconColor: accent,
                            title: 'Riwayat Absensi',
                            subtitle: 'Rekap kehadiran bulanan',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const AbsensiScreen()),
                            ),
                            isSmallScreen: isSmallScreen,
                          ),
                          const _TileDivider(),
                          _MenuTile(
                            icon: Icons.school_rounded,
                            iconColor: accent,
                            title: 'Riwayat Pendidikan',
                            subtitle: 'Jenjang & sertifikasi',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => PendidikanScreen(user: user)),
                            ),
                            isSmallScreen: isSmallScreen,
                          ),
                          const _TileDivider(),
                          _MenuTile(
                            icon: Icons.diversity_3_rounded,
                            iconColor: accent,
                            title: 'Data Keluarga',
                            subtitle: 'Pasangan & tanggungan',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => KeluargaScreen(user: user)),
                            ),
                            isSmallScreen: isSmallScreen,
                          ),
                          const _TileDivider(),
                          _MenuTile(
                            icon: Icons.badge_rounded,
                            iconColor: accent,
                            title: 'Curriculum Vitae (CV)',
                            subtitle: 'Ringkasan biodata & profil riwayat hidup',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => CvScreen(user: user)),
                            ),
                            isSmallScreen: isSmallScreen,
                          ),
                          const _TileDivider(),
                          _MenuTile(
                            icon: Icons.description_rounded,
                            iconColor: accent,
                            title: 'Dokumen Surat (SDM)',
                            subtitle: 'Surat Kerja (SK) & Surat Diklat',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) =>
                                      DokumenResmiScreen(user: user)),
                            ),
                            isSmallScreen: isSmallScreen,
                          ),
                          const _TileDivider(),
                          _MenuTile(
                            icon: Icons.event_available_rounded,
                            iconColor: accent,
                            title: 'Data & Surat Cuti',
                            subtitle:
                                'Riwayat cuti dari web & cetak surat izin cuti',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) =>
                                      PengajuanCutiScreen(user: user)),
                            ),
                            isSmallScreen: isSmallScreen,
                          ),
                          const _TileDivider(),
                          _MenuTile(
                            icon: Icons.emoji_events_rounded,
                            iconColor: accent,
                            title: 'Prestasi & Sanksi',
                            subtitle: 'Riwayat penghargaan & sanksi disiplin',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) =>
                                      PrestasiSanksiScreen(user: user)),
                            ),
                            isLast: true,
                            isSmallScreen: isSmallScreen,
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      const _SectionLabel('LAINNYA'),
                      const SizedBox(height: 10),
                      _MenuCard(
                        children: [
                          _MenuTile(
                            icon: Icons.settings_rounded,
                            iconColor: hintGrey,
                            title: 'Pengaturan',
                            subtitle: 'Notifikasi & preferensi aplikasi',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const PengaturanScreen()),
                            ),
                            isFirst: true,
                            isLast: true,
                            isSmallScreen: isSmallScreen,
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      _buildLogoutButton(context, isSmallScreen),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          'PERUMDAM Tirta Darma Ayu • v1.0.0',
                          style: TextStyle(
                            fontSize: isSmallScreen ? 10.0 : 11.0,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isSmallScreen) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + (isSmallScreen ? 8.0 : 12.0),
        20,
        isSmallScreen ? 56.0 : 64.0,
      ),
      decoration: BoxDecoration(
        color: navy,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.water_drop_rounded,
                          size: 11, color: Colors.white70),
                      const SizedBox(width: 5),
                      Text(
                        'PERUMDAM TIRTA DARMA AYU',
                        style: TextStyle(
                          fontSize: isSmallScreen ? 7.0 : 9.0,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.85),
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: isSmallScreen ? 32.0 : 36.0,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(11),
                          onTap: () => Navigator.maybePop(context),
                          child: Container(
                            width: isSmallScreen ? 32.0 : 36.0,
                            height: isSmallScreen ? 32.0 : 36.0,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Icon(Icons.chevron_left_rounded,
                                color: Colors.white,
                                size: isSmallScreen ? 19.0 : 22.0),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isSmallScreen ? 40.0 : 44.0,
                  ),
                  child: Text(
                    'Profil Saya',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isSmallScreen ? 15.0 : 17.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityCard(BuildContext context, bool isSmallScreen) {
    final isDark = AppColors.isDark(context);

    return ValueListenableBuilder<UiVersion>(
      valueListenable: ThemeController.instance.uiVersion,
      builder: (context, version, _) {
        if (version == UiVersion.v2) {
          // ==================== LAYOUT V2: HORIZONTAL SIDE-BY-SIDE ====================
          final avatarSize = isSmallScreen ? 72.0 : 84.0;
          return _ProfileGlassSurface(
            radius: 24,
            blurSigma: 12,
            enableBlur: true,
            padding: EdgeInsets.all(isSmallScreen ? 16.0 : 20.0),
            child: Column(
              children: [
                // Baris Atas: Foto Profil di KIRI, Info Pegawai di KANAN
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: avatarSize,
                          height: avatarSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [Color(0xFF06B6D4), Color(0xFF2563EB)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.92),
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0284C7)
                                    .withValues(alpha: 0.32),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: user.fotoUrl != null
                              ? ClipOval(
                                  child: Image.network(
                                    user.fotoUrl!,
                                    width: avatarSize - 6,
                                    height: avatarSize - 6,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Text(
                                  user.initials,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isSmallScreen ? 22.0 : 26.0,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                        ),
                        Positioned(
                          right: 2,
                          bottom: 2,
                          child: Container(
                            width: isSmallScreen ? 14.0 : 16.0,
                            height: isSmallScreen ? 14.0 : 16.0,
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 2.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${user.name}${user.gelar.isNotEmpty ? ', ${user.gelar}' : ''}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 15.5 : 17.5,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user.jabatan,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 11.5 : 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _buildBadgeChip(
                                label: 'NIK ${user.nik}',
                                color: const Color(0xFF0284C7),
                                textColor: isDark
                                    ? const Color(0xFF7DD3FC)
                                    : const Color(0xFF0369A1),
                                isDark: isDark,
                                isSmallScreen: isSmallScreen,
                              ),
                              _buildBadgeChip(
                                label: 'Gol. ${user.golongan}',
                                color: const Color(0xFF10B981),
                                textColor: isDark
                                    ? const Color(0xFF6EE7B7)
                                    : const Color(0xFF047857),
                                isDark: isDark,
                                isSmallScreen: isSmallScreen,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : const Color(0xFF94A3B8).withValues(alpha: 0.24),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                _buildQuickActionsRow(
                  context,
                  isSmallScreen: isSmallScreen,
                  wideAlignment: MainAxisAlignment.spaceAround,
                ),
              ],
            ),
          );
        }

        // ==================== LAYOUT V1 KLASIK ====================
        final avatarSize = isSmallScreen ? 68.0 : 78.0;
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Container(
              width: double.infinity,
              margin: EdgeInsets.only(top: avatarSize / 2),
              child: _ProfileGlassSurface(
                radius: 20,
                blurSigma: 12,
                enableBlur: true,
                padding: EdgeInsets.fromLTRB(
                  isSmallScreen ? 14.0 : 18.0,
                  avatarSize / 2 + (isSmallScreen ? 10.0 : 14.0),
                  isSmallScreen ? 14.0 : 18.0,
                  isSmallScreen ? 14.0 : 18.0,
                ),
                child: Column(
                  children: [
                    Text(
                      '${user.name}${user.gelar.isNotEmpty ? ', ${user.gelar}' : ''}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isSmallScreen ? 14.5 : 16.0,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user.jabatan,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isSmallScreen ? 11.0 : 12.0,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    SizedBox(height: isSmallScreen ? 14.0 : 18.0),
                    Row(
                      children: [
                        Expanded(
                          child: _StatColumn(
                            icon: Icons.arrow_upward_rounded,
                            iconColor: const Color(0xFF27AE60),
                            label: 'Golongan',
                            value: user.golongan,
                            isSmallScreen: isSmallScreen,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: isSmallScreen ? 30.0 : 34.0,
                          color: AppColors.divider(context),
                        ),
                        Expanded(
                          child: _StatColumn(
                            icon: Icons.arrow_downward_rounded,
                            iconColor: danger,
                            label: 'NIK',
                            value: user.nik,
                            isSmallScreen: isSmallScreen,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: isSmallScreen ? 16.0 : 20.0),
                    _buildQuickActionsRow(
                      context,
                      isSmallScreen: isSmallScreen,
                      wideAlignment: MainAxisAlignment.spaceBetween,
                    ),
                  ],
                ),
              ),
            ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: avatarSize,
                  height: avatarSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5B9BD5), Color(0xFF3873B8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: user.fotoUrl != null
                      ? ClipOval(
                          child: Image.network(
                            user.fotoUrl!,
                            width: avatarSize - 6,
                            height: avatarSize - 6,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Text(
                          user.initials,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isSmallScreen ? 19.0 : 22.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: Container(
                    width: isSmallScreen ? 12.0 : 14.0,
                    height: isSmallScreen ? 12.0 : 14.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFF27AE60),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.4),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildBadgeChip({
    required String label,
    required Color color,
    required Color textColor,
    required bool isDark,
    required bool isSmallScreen,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.34 : 0.25),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: isSmallScreen ? 10.0 : 11.0,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildQuickActionsRow(
    BuildContext context, {
    required bool isSmallScreen,
    required MainAxisAlignment wideAlignment,
  }) {
    final actions = [
      _QuickAction(
        icon: Icons.fact_check_rounded,
        label: 'Absensi',
        isSmallScreen: isSmallScreen,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AbsensiScreen()),
        ),
      ),
      _QuickAction(
        icon: Icons.workspace_premium_rounded,
        label: 'Golongan',
        isSmallScreen: isSmallScreen,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => GolonganScreen(user: user)),
        ),
      ),
      _QuickAction(
        icon: Icons.emoji_events_rounded,
        label: 'Prestasi',
        isSmallScreen: isSmallScreen,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PrestasiScreen(user: user)),
        ),
      ),
      _QuickAction(
        icon: Icons.school_rounded,
        label: 'Pendidikan',
        isSmallScreen: isSmallScreen,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PendidikanScreen(user: user)),
        ),
      ),
      _QuickAction(
        icon: Icons.diversity_3_rounded,
        label: 'Keluarga',
        isSmallScreen: isSmallScreen,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => KeluargaScreen(user: user)),
        ),
      ),
      _QuickAction(
        icon: Icons.badge_rounded,
        label: 'CV',
        isSmallScreen: isSmallScreen,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => CvScreen(user: user)),
        ),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 380) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (int i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 14),
                  actions[i],
                ],
              ],
            ),
          );
        }

        return Row(
          mainAxisAlignment: wideAlignment,
          children: actions,
        );
      },
    );
  }

  Widget _buildLogoutButton(BuildContext context, bool isSmallScreen) {
    final isDark = AppColors.isDark(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _confirmLogout(context),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          height: isSmallScreen ? 44.0 : 50.0,
          decoration: BoxDecoration(
            color: isDark
                ? danger.withValues(alpha: 0.14)
                : Color.alphaBlend(
                    danger.withValues(alpha: 0.06),
                    Colors.white.withValues(alpha: 0.72),
                  ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: danger.withValues(alpha: isDark ? 0.55 : 0.65),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.logout_rounded,
                  size: isSmallScreen ? 16.0 : 18.0, color: danger),
              const SizedBox(width: 8),
              Text(
                'Keluar',
                style: TextStyle(
                  fontSize: isSmallScreen ? 13.0 : 14.0,
                  fontWeight: FontWeight.w700,
                  color: danger,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Menampilkan dialog konfirmasi sebelum benar-benar keluar, supaya
  /// pengguna tidak tidak sengaja ter-logout saat salah ketuk.
  Future<void> _confirmLogout(BuildContext context) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0xFF061124).withValues(alpha: 0.44),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: _ProfileGlassSurface(
              radius: 22,
              blurSigma: 14,
              enableBlur: true,
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: danger.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: danger.withValues(alpha: 0.25),
                          ),
                        ),
                        child: const Icon(
                          Icons.logout_rounded,
                          color: danger,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Keluar Akun?',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary(dialogContext),
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Kamu akan keluar dari akun ini dan perlu login ulang untuk mengakses aplikasi.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary(dialogContext),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Batal',
                              style: TextStyle(
                                color: AppColors.textSecondary(dialogContext),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: danger,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Ya, Keluar',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (konfirmasi == true && context.mounted) {
      await ApiService.logout();

      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }
}

class _StatColumn extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final bool isSmallScreen;

  const _StatColumn({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.isSmallScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: isSmallScreen ? 12.0 : 14.0, color: iconColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: isSmallScreen ? 9.5 : 10.5,
                color: AppColors.textSecondary(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          value,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: isSmallScreen ? 12.0 : 13.5,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary(context),
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isSmallScreen;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isSmallScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: isSmallScreen ? 42.0 : 46.0,
            height: isSmallScreen ? 42.0 : 46.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : ProfileScreen.accent.withValues(alpha: 0.20),
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: ProfileScreen.navy.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: Icon(icon,
                size: isSmallScreen ? 18.0 : 20.0,
                color: ProfileScreen.accent),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: isSmallScreen ? 9.5 : 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.bold,
        color: AppColors.textSecondary(context),
        letterSpacing: 0.6,
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final List<Widget> children;
  const _MenuCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return _ProfileGlassSurface(
      radius: 18,
      blurSigma: 16,
      child: Column(children: children),
    );
  }
}

class _TileDivider extends StatelessWidget {
  const _TileDivider();

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Divider(
        height: 1,
        thickness: 1,
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFF94A3B8).withValues(alpha: 0.18),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isFirst;
  final bool isLast;
  final bool isSmallScreen;

  const _MenuTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isFirst = false,
    this.isLast = false,
    this.isSmallScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.vertical(
          top: isFirst ? const Radius.circular(18) : Radius.zero,
          bottom: isLast ? const Radius.circular(18) : Radius.zero,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isSmallScreen ? 14.0 : 16.0,
            vertical: isSmallScreen ? 12.0 : 14.0,
          ),
          child: Row(
            children: [
              Container(
                width: isSmallScreen ? 36.0 : 40.0,
                height: isSmallScreen ? 36.0 : 40.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: iconColor.withValues(alpha: isDark ? 0.28 : 0.20),
                  ),
                ),
                child: Icon(icon,
                    size: isSmallScreen ? 17.0 : 19.0, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: isSmallScreen ? 12.5 : 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isSmallScreen ? 10.5 : 11.5,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  size: 20,
                  color: isDark
                      ? const Color(0xFF64748B)
                      : const Color(0xFF94A3B8)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wadah kartu frosted glass reusable untuk halaman Profil Saya.
class _ProfileGlassSurface extends StatelessWidget {
  final Widget child;
  final double radius;
  final double blurSigma;
  final bool enableBlur;
  final EdgeInsetsGeometry? padding;

  const _ProfileGlassSurface({
    required this.child,
    this.radius = 20,
    this.blurSigma = 12,
    this.enableBlur = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final innerPanel = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFF172235).withValues(alpha: 0.78),
                  const Color(0xFF101829).withValues(alpha: 0.72),
                ]
              : [
                  Colors.white.withValues(alpha: 0.80),
                  const Color(0xFFF0F9FF).withValues(alpha: 0.68),
                ],
        ),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.90),
          width: 1.2,
        ),
      ),
      child: child,
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.36)
                : ProfileScreen.navy.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.18)
                : const Color(0xFF0284C7).withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: enableBlur
          ? RepaintBoundary(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                  child: innerPanel,
                ),
              ),
            )
          : innerPanel,
    );
  }
}