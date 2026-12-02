import 'dart:ui';

import 'package:flutter/material.dart';
import '../../login_screen.dart';
import '../../models/user_role.dart';
import '../../services/api_service.dart';
import '../../services/theme_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glass_ui.dart';
import 'cv_screen.dart';
import 'dokumen_resmi_screen.dart';
import 'golongan_screen.dart';
import 'keluarga_screen.dart';
import 'pendidikan_screen.dart';
import 'pengajuan_cuti_screen.dart';
import 'prestasi_screen.dart';

class ProfileDetailScreen extends StatelessWidget {
  final AppUser user;
  final bool showBackButton;

  const ProfileDetailScreen({
    super.key,
    required this.user,
    this.showBackButton = true,
  });

  static const Color navy = Color(0xFF0D2C6E);
  static const Color navyDark = Color(0xFF0A2257);
  static const Color accent = Color(0xFF2E86AB);
  static const Color green = Color(0xFF27AE60);
  static const Color danger = Color(0xFFE74C3C);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;
    final isDark = AppColors.isDark(context);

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
                      _buildSummaryCard(context, isSmallScreen),
                      const SizedBox(height: 22),
                      _buildTabs(context, isSmallScreen),
                      const SizedBox(height: 20),
                      const GlassSectionLabel('DATA PRIBADI'),
                      const SizedBox(height: 10),
                      _CardContainer(
                        child: Column(
                          children: [
                            _DataRow(
                              icon: Icons.calendar_today_rounded,
                              label: 'Tempat & Tgl. Lahir',
                              value: user.tempatTanggalLahir,
                              isSmallScreen: isSmallScreen,
                            ),
                            const _RowDivider(),
                            _DataRow(
                              icon: Icons.favorite_border_rounded,
                              label: 'Status Pernikahan',
                              value: user.statusPernikahan,
                              isSmallScreen: isSmallScreen,
                            ),
                            const _RowDivider(),
                            _DataRow(
                              icon: Icons.location_on_outlined,
                              label: 'Alamat Rumah',
                              value: user.alamat,
                              isSmallScreen: isSmallScreen,
                            ),
                            const _RowDivider(),
                            _DataRow(
                              icon: Icons.phone_outlined,
                              label: 'No. Telp / HP',
                              value: user.noTelp,
                              isLast: true,
                              isSmallScreen: isSmallScreen,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const GlassSectionLabel('KEPEGAWAIAN'),
                      const SizedBox(height: 10),
                      _CardContainer(
                        child: Column(
                          children: [
                            _DataRow(
                              icon: Icons.swap_horiz_rounded,
                              label: 'Jabatan',
                              value: user.jabatan,
                              isSmallScreen: isSmallScreen,
                            ),
                            const _RowDivider(),
                            _DataRow(
                              icon: Icons.work_outline_rounded,
                              label: 'Unit Kerja',
                              value: user.unitKerja,
                              isSmallScreen: isSmallScreen,
                            ),
                            const _RowDivider(),
                            _DataRow(
                              icon: Icons.wb_sunny_outlined,
                              label: 'Golongan',
                              value: user.golongan,
                              isLast: true,
                              isSmallScreen: isSmallScreen,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      _buildLogoutButton(context, isSmallScreen),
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
                      Flexible(
                        child: Text(
                          'PERUMDAM TIRTA DARMA AYU',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isSmallScreen ? 7.0 : 9.0,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.85),
                            letterSpacing: 0.6,
                          ),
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
                if (showBackButton)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _CircleIconButton(
                      icon: Icons.chevron_left_rounded,
                      onTap: () => Navigator.pop(context),
                      isSmallScreen: isSmallScreen,
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal:
                        showBackButton ? (isSmallScreen ? 40.0 : 44.0) : 0.0,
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

  Widget _buildSummaryCard(BuildContext context, bool isSmallScreen) {
    final isDark = AppColors.isDark(context);

    return ValueListenableBuilder<UiVersion>(
      valueListenable: ThemeController.instance.uiVersion,
      builder: (context, version, _) {
        if (version == UiVersion.v2) {
          // ==================== LAYOUT V2: FROSTED GLASS ====================
          final avatarSize = isSmallScreen ? 72.0 : 84.0;
          return _DetailGlassSurface(
            borderRadius: 24,
            enableBlur: true,
            blurSigma: 12,
            padding: EdgeInsets.all(isSmallScreen ? 16.0 : 20.0),
            child: Column(
              children: [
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
                _gradientHairline(isDark),
                const SizedBox(height: 14),
                _buildQuickActionsBar(
                  context,
                  isSmallScreen: isSmallScreen,
                  wideAlignment: MainAxisAlignment.spaceAround,
                ),
              ],
            ),
          );
        }

        // ==================== LAYOUT V1 KLASIK + GLASS ====================
        final avatarSize = isSmallScreen ? 68.0 : 78.0;
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            _DetailGlassSurface(
              width: double.infinity,
              margin: EdgeInsets.only(top: avatarSize / 2),
              borderRadius: 20,
              enableBlur: true,
              blurSigma: 12,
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
                  const SizedBox(height: 8),
                  _buildBadgeChip(
                    label: 'NIK ${user.nik}',
                    color: const Color(0xFF0284C7),
                    textColor: isDark
                        ? const Color(0xFF7DD3FC)
                        : const Color(0xFF0369A1),
                    isDark: isDark,
                    isSmallScreen: isSmallScreen,
                  ),
                  SizedBox(height: isSmallScreen ? 14.0 : 18.0),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _SummaryColumn(
                            label: 'GOLONGAN',
                            isSmallScreen: isSmallScreen,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isSmallScreen ? 6.0 : 8.0,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(
                                  alpha: isDark ? 0.22 : 0.12,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: accent.withValues(
                                    alpha: isDark ? 0.34 : 0.22,
                                  ),
                                ),
                              ),
                              child: Text(
                                user.golongan,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isDark
                                      ? const Color(0xFF7DD3FC)
                                      : const Color(0xFF0369A1),
                                  fontSize: isSmallScreen ? 9.5 : 11.0,
                                  fontWeight: FontWeight.bold,
                                  height: 1.15,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.10)
                              : const Color(0xFF94A3B8).withValues(alpha: 0.22),
                        ),
                        Expanded(
                          child: _SummaryColumn(
                            label: 'UNIT KERJA',
                            isSmallScreen: isSmallScreen,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              child: Text(
                                user.unitKerjaSingkat,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 10.0 : 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary(context),
                                  height: 1.15,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.10)
                              : const Color(0xFF94A3B8).withValues(alpha: 0.22),
                        ),
                        Expanded(
                          child: _SummaryColumn(
                            label: 'STATUS',
                            isSmallScreen: isSmallScreen,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              child: Text(
                                user.status,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 10.0 : 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? const Color(0xFF6EE7B7)
                                      : green,
                                  height: 1.15,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 16.0 : 20.0),
                  _buildQuickActionsBar(
                    context,
                    isSmallScreen: isSmallScreen,
                    wideAlignment: MainAxisAlignment.spaceBetween,
                  ),
                ],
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
                      color: green,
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
        color: color.withValues(alpha: isDark ? 0.22 : 0.11),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.38 : 0.24),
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

  Widget _gradientHairline(bool isDark) {
    return Container(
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
    );
  }

  Widget _buildQuickActionsBar(
    BuildContext context, {
    required bool isSmallScreen,
    required MainAxisAlignment wideAlignment,
  }) {
    final actions = [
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
      _QuickAction(
        icon: Icons.description_rounded,
        label: 'Dokumen Surat',
        isSmallScreen: isSmallScreen,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DokumenResmiScreen(user: user)),
        ),
      ),
      _QuickAction(
        icon: Icons.event_available_rounded,
        label: 'Cuti',
        isSmallScreen: isSmallScreen,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PengajuanCutiScreen(user: user)),
        ),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 540) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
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

  Widget _buildTabs(BuildContext context, bool isSmallScreen) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          _TabChip(
            label: 'Profile',
            selected: true,
            onTap: null,
            isSmallScreen: isSmallScreen,
          ),
          const SizedBox(width: 8),
          _TabChip(
            label: 'Dokumen Surat',
            selected: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => DokumenResmiScreen(user: user)),
            ),
            isSmallScreen: isSmallScreen,
          ),
          const SizedBox(width: 8),
          _TabChip(
            label: 'Pendidikan',
            selected: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PendidikanScreen(user: user)),
            ),
            isSmallScreen: isSmallScreen,
          ),
          const SizedBox(width: 8),
          _TabChip(
            label: 'Keluarga',
            selected: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => KeluargaScreen(user: user)),
            ),
            isSmallScreen: isSmallScreen,
          ),
          const SizedBox(width: 8),
          _TabChip(
            label: 'CV',
            selected: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => CvScreen(user: user)),
            ),
            isSmallScreen: isSmallScreen,
          ),
          const SizedBox(width: 8),
          _TabChip(
            label: 'Golongan',
            selected: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => GolonganScreen(user: user)),
            ),
            isSmallScreen: isSmallScreen,
          ),
          const SizedBox(width: 8),
          _TabChip(
            label: 'Prestasi',
            selected: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PrestasiScreen(user: user)),
            ),
            isSmallScreen: isSmallScreen,
          ),
          const SizedBox(width: 8),
          _TabChip(
            label: 'Cuti',
            selected: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PengajuanCutiScreen(user: user)),
            ),
            isSmallScreen: isSmallScreen,
          ),
        ],
      ),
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
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: _DetailGlassSurface(
              borderRadius: 22,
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
                              horizontal: 12,
                              vertical: 11,
                            ),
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
                              horizontal: 12,
                              vertical: 11,
                            ),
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

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isSmallScreen;

  const _CircleIconButton({
    required this.icon,
    required this.onTap,
    this.isSmallScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: onTap,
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
              child: Icon(
                icon,
                color: Colors.white,
                size: isSmallScreen ? 19.0 : 22.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  final String label;
  final Widget child;
  final bool isSmallScreen;

  const _SummaryColumn({
    required this.label,
    required this.child,
    this.isSmallScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isSmallScreen ? 8.5 : 9.5,
            color: AppColors.textSecondary(context),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 6),
        child,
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
                    : ProfileDetailScreen.accent.withValues(alpha: 0.20),
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: ProfileDetailScreen.navy.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: Icon(
              icon,
              size: isSmallScreen ? 18.0 : 20.0,
              color: ProfileDetailScreen.accent,
            ),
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

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool isSmallScreen;

  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.isSmallScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final EdgeInsets padding = EdgeInsets.symmetric(
      horizontal: isSmallScreen ? 12.0 : 16.0,
      vertical: isSmallScreen ? 9.0 : 11.0,
    );

    if (selected) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0D2C6E), Color(0xFF1D4ED8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.28),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: ProfileDetailScreen.navy.withValues(alpha: 0.24),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: isSmallScreen ? 11.0 : 12.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: _DetailGlassSurface(
          borderRadius: 13,
          padding: padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: isSmallScreen ? 11.0 : 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary(context),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 15,
                color: isDark
                    ? const Color(0xFF64748B)
                    : const Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardContainer extends StatelessWidget {
  final Widget child;

  const _CardContainer({required this.child});

  @override
  Widget build(BuildContext context) {
    return _DetailGlassSurface(
      width: double.infinity,
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: child,
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Divider(
      height: 1,
      thickness: 1,
      color: isDark
          ? Colors.white.withValues(alpha: 0.08)
          : const Color(0xFF94A3B8).withValues(alpha: 0.18),
    );
  }
}

class _DataRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;
  final bool isSmallScreen;

  const _DataRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
    this.isSmallScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 14, bottom: isLast ? 14 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassIconBox(
            icon: icon,
            color: ProfileDetailScreen.accent,
            size: isSmallScreen ? 36.0 : 40.0,
            iconSize: isSmallScreen ? 17.0 : 19.0,
            borderRadius: 11,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 10.5 : 11.5,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 12.0 : 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                    height: 1.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Wadah kartu frosted glass yang menyamakan pewarnaan, highlight tepi putih,
/// dan kedalaman bayangan dengan halaman Profil Saya.
class _DetailGlassSurface extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final bool enableBlur;
  final double blurSigma;

  const _DetailGlassSurface({
    required this.child,
    this.borderRadius = 18,
    this.padding,
    this.margin,
    this.width,
    this.enableBlur = false,
    this.blurSigma = 12,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return GlassSurface(
      width: width,
      margin: margin,
      padding: padding,
      borderRadius: borderRadius,
      enableBlur: enableBlur,
      blurSigma: blurSigma,
      borderWidth: 1.2,
      borderColor: isDark
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.white.withValues(alpha: 0.90),
      gradientColors: isDark
          ? [
              const Color(0xFF172235).withValues(alpha: 0.78),
              const Color(0xFF101829).withValues(alpha: 0.72),
            ]
          : [
              Colors.white.withValues(alpha: 0.80),
              const Color(0xFFF0F9FF).withValues(alpha: 0.68),
            ],
      boxShadow: [
        BoxShadow(
          color: isDark
              ? Colors.black.withValues(alpha: 0.36)
              : ProfileDetailScreen.navy.withValues(alpha: 0.08),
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
      child: child,
    );
  }
}
