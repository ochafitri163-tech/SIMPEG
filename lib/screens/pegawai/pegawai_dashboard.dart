import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import '../../models/pegawai_data.dart';
import '../../models/user_role.dart';
import '../../models/pengumuman_model.dart';
import '../../models/absensi_service.dart';
import '../../widgets/notification_bell.dart';
import '../dirut/dashboard_dirut_screen.dart';
import '../kadiv/dashboard_kadiv_screen.dart';
import '../kspi/dashboard_kspi_screen.dart';
import '../tpdpk/dashboard_tpdpk_screen.dart';
import '../sdm/dashboard_sdm_screen.dart';
import '../shared/pengumuman_list_screen.dart';
import '../../widgets/pengumuman_card.dart';
import '../../widgets/floating_nav_bar.dart';
import '../../widgets/glass_ui.dart';
import 'tunjangan_pendidikan_screen.dart';
import 'lembur_screen.dart';
import 'pengaduan_pegawai_screen.dart';
import 'payroll_screen.dart';
import 'profile_detail_screen.dart';
import 'profile_screen.dart';
import 'status_pengaduan_screen.dart';
import 'thr_screen.dart';
import 'absensi_detail_screen.dart';
import '../../theme/app_colors.dart';
import '../../services/onesignal_service.dart';
import '../../services/theme_controller.dart';

/// Ambil ringkasan kehadiran periode terbaru milik pegawai yang sedang
/// login dari API (`/absensi`, prioritas rekap `SET Absensi` web `attendance`).
Future<AttendanceSummary> _fetchAttendanceBulanIni() async {
  final now = DateTime.now();
  final labelBulanIni = AbsensiService.currentBulanLabel(now);

  try {
    return await AbsensiService.ringkasanBulan(
      tahun: now.year,
      bulan: now.month,
      bulanLabel: labelBulanIni,
    );
  } catch (_) {
    return AttendanceSummary(
      bulanLabel: labelBulanIni,
      hadir: 0,
      telat: 0,
      izin: 0,
    );
  }
}

class PegawaiDashboard extends StatefulWidget {
  final AppUser user;
  const PegawaiDashboard({super.key, required this.user});

  @override
  State<PegawaiDashboard> createState() => _PegawaiDashboardState();
}

class _PegawaiDashboardState extends State<PegawaiDashboard> {
  static const Color _navy = Color(0xFF0D2C6E);
  static const Color _accent = Color(0xFF2E86AB);

  int _bottomNavIndex = 0;
  late Future<AttendanceSummary> _attendanceFuture;

  @override
  void initState() {
    super.initState();
    _attendanceFuture = _fetchAttendanceBulanIni();
    // Pop-up pengumuman otomatis SETIAP KALI aplikasi/dashboard dibuka
    // jika ada pengumuman aktif dari web yang ditujukan untuk role pengguna.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      OneSignalService.instance.ensurePermissionAndSync(
        widget.user.nik,
        role: widget.user.role.name,
        divisiKadiv: widget.user.divisiKadiv?.name,
      );
      _tampilkanPopupPengumuman();
    });
  }

  /// Menampilkan pop-up detail pengumuman teratas yang sedang tayang.
  /// Dipanggil sekali setiap dashboard dibuka.
  Future<void> _tampilkanPopupPengumuman() async {
    try {
      final list = await PengumumanService.tayangSekali(widget.user.role);
      if (!mounted || list.isEmpty) return;
      await showPengumumanPopup(context, list.first);
    } catch (_) {
      // Diamkan error jaringan; kartu tetap tampil di Beranda.
    }
  }

  void _onBottomNavTap(int index) {
    setState(() => _bottomNavIndex = index);
  }

  Future<void> _refresh() async {
    setState(() {
      _attendanceFuture = _fetchAttendanceBulanIni();
    });
    _tampilkanPopupPengumuman();
    await _attendanceFuture;
  }

  void _openAbsensiDetail() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AbsensiDetailScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder<UiVersion>(
      valueListenable: ThemeController.instance.uiVersion,
      builder: (context, version, _) {
        final extendForGlassNav =
            _bottomNavIndex == 0 && version == UiVersion.v2;

        return Scaffold(
          backgroundColor:
              isDark ? const Color(0xFF0A101B) : const Color(0xFFF2F7FC),
          extendBody: extendForGlassNav,
          resizeToAvoidBottomInset: false,
          body: SafeArea(
            top: true,
            bottom: false,
            child: IndexedStack(
              index: _bottomNavIndex,
              children: [
                _buildBerandaTab(extendForGlassNav),
                // Tab tengah: role approval (Kadiv, KSPI, TPDPK, Direktur, SDM)
                // menampilkan dashboard tugasnya sendiri (verifikasi/approval
                // pengaduan) di sini, karena tugas itu sudah menggantikan
                // "Status Pengaduan" milik Pegawai biasa.
                StatusPengaduanScreen(
                    user: widget.user, showBackButton: false),
                ProfileDetailScreen(user: widget.user, showBackButton: false),
              ],
            ),
          ),
          bottomNavigationBar: _buildBottomNav(context),
        );
      },
    );
  }

  // ==================== TAB: BERANDA ====================
  Widget _buildBerandaTab(bool hasFloatingBottomNav) {
    final fullName = widget.user.name.trim().isEmpty
        ? 'Pengguna'
        : widget.user.name.trim();
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSmallScreen = screenWidth < 400;
    final crossAxisCount = screenWidth > 900 ? 6 : (screenWidth > 600 ? 4 : 3);

    final isDirut = widget.user.role == UserRole.direktur;
    final isKspi = widget.user.role == UserRole.kspi;
    final isTpdpk = widget.user.role == UserRole.tpdpk ||
        widget.user.nik == '1711161' ||
        widget.user.name.toLowerCase().contains('dodi');
    final isKadiv = widget.user.role == UserRole.kadivKategori ||
        widget.user.nik == '1711251' ||
        widget.user.nik == '1711571' ||
        widget.user.name.toLowerCase().contains('ghani') ||
        widget.user.name.toLowerCase().contains('nurkhuliyah') ||
        widget.user.name.toLowerCase().contains('nukhuliyah');
    // 5. Manajer SDM: hanya untuk NIK 1711254 (Heddy Kelana)
    final isSdm = widget.user.isManajerSdm;

    final menuItems = <_QuickMenuItem>[
      // Menu Tugas hanya untuk yang berkepentingan dan memiliki wewenang:
      // 1. KSPI: Dipisah menjadi 2 tugas (Tugas KSPI & Tugas TPDPK)
      if (isKspi) ...[
        _QuickMenuItem(
          label: 'Tugas KSPI',
          icon: Icons.assignment_turned_in_rounded,
          builder: (_) => DashboardKspiScreen(user: widget.user, showBackButton: true),
        ),
        _QuickMenuItem(
          label: 'Tugas TPDPK',
          icon: Icons.fact_check_rounded,
          builder: (_) => DashboardTpdpkScreen(user: widget.user, showBackButton: true),
        ),
      ]
      // 2. Direktur (Dirut)
      else if (isDirut)
        _QuickMenuItem(
          label: 'Tugas Direktur',
          icon: Icons.assignment_turned_in_rounded,
          builder: (_) => DashboardDirutScreen(user: widget.user, showBackButton: true),
        )
      // 3. TPDPK (Dodi Sudrajat)
      else if (isTpdpk)
        _QuickMenuItem(
          label: 'Tugas TPDPK',
          icon: Icons.assignment_turned_in_rounded,
          builder: (_) => DashboardTpdpkScreen(user: widget.user, showBackButton: true),
        )
      // 4. Kadiv Teknik & Kadiv Administrasi
      else if (isKadiv)
        _QuickMenuItem(
          label: 'Tugas Kadiv',
          icon: Icons.assignment_turned_in_rounded,
          builder: (_) => DashboardKadivScreen(user: widget.user, showBackButton: true),
        )
      // 5. Manajer SDM (Heddy Kelana, NIK: 1711254)
      else if (isSdm)
        _QuickMenuItem(
          label: 'Tugas SDM',
          icon: Icons.assignment_turned_in_rounded,
          builder: (_) => DashboardSdmScreen(user: widget.user, showBackButton: true),
        ),
      // (Pegawai biasa: menu tugas dihapus)
      _QuickMenuItem(
          label: 'Payroll',
          icon: Icons.description_rounded,
          builder: (_) => PayrollScreen(user: widget.user)),
      _QuickMenuItem(
          label: 'THR',
          icon: Icons.card_travel_rounded,
          builder: (_) => ThrScreen(user: widget.user)),
      _QuickMenuItem(
          label: 'Pengaduan',
          icon: Icons.chat_bubble_rounded,
          builder: (_) => PengaduanPegawaiScreen(user: widget.user)),
      _QuickMenuItem(
          label: 'Lembur',
          icon: Icons.access_time_filled_rounded,
          builder: (_) => LemburScreen(user: widget.user)),
      _QuickMenuItem(
          label: 'Tunjangan Pendidikan\n& Insentif Pekerjaan',
          icon: Icons.school_rounded,
          builder: (_) => TunjanganPendidikanScreen(user: widget.user)),
    ];

    return FutureBuilder<AttendanceSummary>(
      future: _attendanceFuture,
      builder: (context, snapshot) {
        final summary = snapshot.data ??
            const AttendanceSummary(
                bulanLabel: '...', hadir: 0, telat: 0, izin: 0);
        final isLoading = snapshot.connectionState == ConnectionState.waiting;

        return Stack(
          children: [
            const Positioned.fill(
              child: RepaintBoundary(
                child: IgnorePointer(
                  child: GlassAtmosphereBackground(),
                ),
              ),
            ),
            SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(fullName, isSmallScreen),
                  Transform.translate(
                    offset: const Offset(0, -28),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _buildScheduleCard(isSmallScreen),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'RINGKASAN KEHADIRAN · ${summary.bulanLabel.toUpperCase()}',
                            style: TextStyle(
                              fontSize: isSmallScreen ? 9 : 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: AppColors.textSecondary(context),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _openAbsensiDetail,
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4.5),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : Colors.white.withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: _accent.withValues(alpha: 0.25),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Detail',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: _accent,
                                        ),
                                      ),
                                      SizedBox(width: 2),
                                      Icon(Icons.chevron_right_rounded,
                                          size: 14, color: _accent),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: isLoading
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        : _buildAttendanceSection(summary, isSmallScreen),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: _buildInfoBanner(summary, isSmallScreen),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                    child: Text(
                      'MENU UTAMA',
                      style: TextStyle(
                        fontSize: isSmallScreen ? 10 : 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: menuItems.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: isSmallScreen ? 10 : 14,
                        crossAxisSpacing: isSmallScreen ? 10 : 14,
                        childAspectRatio: screenWidth > 900
                            ? 1.10
                            : (screenWidth > 600
                                ? 0.98
                                : (isSmallScreen ? 0.80 : 0.88)),
                      ),
                      itemBuilder: (context, index) {
                        final item = menuItems[index];
                        return _QuickMenuCircle(
                          item: item,
                          index: index,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: item.builder),
                            );
                          },
                          isSmallScreen: isSmallScreen,
                        );
                      },
                    ),
                  ),
                  // ============== BERITA & PENGUMUMAN (paling bawah) ==============
                  // Menampilkan banner berita & pengumuman kantor yang diinput dari web.
                  // Hanya muncul bila ada pengumuman aktif; otomatis ter-update via stream.
                  PengumumanCard(
                    role: widget.user.role,
                    onLihatSemua: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            PengumumanListScreen(role: widget.user.role),
                      ),
                    ),
                  ),
                  SizedBox(height: hasFloatingBottomNav ? 104 : 24),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(String fullName, bool isSmallScreen) {
    final String initial = fullName.isNotEmpty ? fullName[0].toUpperCase() : '?';

    Widget headerAction({
      required Widget child,
      String? tooltip,
      VoidCallback? onTap,
    }) {
      final action = Container(
        width: isSmallScreen ? 36 : 40,
        height: isSmallScreen ? 36 : 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.22),
          ),
        ),
        child: child,
      );

      if (onTap == null) return action;
      return Tooltip(
        message: tooltip ?? '',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(13),
            child: action,
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.of(context).padding.top + (isSmallScreen ? 8.0 : 16.0),
          20,
          isSmallScreen ? 42.0 : 58.0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isSmallScreen ? 8 : 10,
                                  vertical: 6,
                                ),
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
                                    const Icon(
                                      Icons.water_drop_rounded,
                                      size: 12,
                                      color: Colors.white70,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'PERUMDAM TIRTA DARMA AYU',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: isSmallScreen ? 8 : 9,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white
                                              .withValues(alpha: 0.85),
                                          letterSpacing: 0.65,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ValueListenableBuilder<ThemeMode>(
                        valueListenable: ThemeController.instance.themeMode,
                        builder: (context, mode, _) {
                          final isDark = mode == ThemeMode.dark;
                          return headerAction(
                            tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
                            onTap: () =>
                                ThemeController.instance.setDark(!isDark),
                            child: Icon(
                              isDark
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_rounded,
                              size: isSmallScreen ? 19 : 21,
                              color: Colors.white,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 7),
                      headerAction(
                        tooltip: 'Muat ulang',
                        onTap: _refresh,
                        child: Icon(
                          Icons.refresh_rounded,
                          size: isSmallScreen ? 20 : 22,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 7),
                      headerAction(
                        child: IconTheme(
                          data: const IconThemeData(color: Colors.white),
                          child: NotificationBell(
                              role: UserRole.pegawai, user: widget.user),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isSmallScreen ? 14 : 18),

                  // Kartu profil kaca frosted di dalam header
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProfileScreen(user: widget.user),
                            ),
                          ),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(isSmallScreen ? 11 : 13),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(alpha: 0.16),
                                  Colors.white.withValues(alpha: 0.08),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.24),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: isSmallScreen ? 48 : 54,
                                  height: isSmallScreen ? 48 : 54,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: 0.34),
                                        Colors.white.withValues(alpha: 0.14),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.48),
                                      width: 1.8,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.12),
                                        blurRadius: 12,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    initial,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: isSmallScreen ? 19 : 22,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Selamat datang,',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.76),
                                          fontSize: isSmallScreen ? 10.5 : 12,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        fullName,
                                        softWrap: true,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: isSmallScreen ? 17 : 20,
                                          height: 1.16,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.25,
                                        ),
                                      ),
                                      const SizedBox(height: 7),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(9),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.18),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.badge_outlined,
                                              size: isSmallScreen ? 13 : 14,
                                              color: Colors.white
                                                  .withValues(alpha: 0.80),
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                'NIK ${widget.user.nik}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.86),
                                                  fontSize:
                                                      isSmallScreen ? 10 : 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  letterSpacing: 0.15,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 22,
                                  color: Colors.white.withValues(alpha: 0.72),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
  }

  Widget _buildScheduleCard(bool isSmallScreen) {
    final now = DateTime.now();
    const hariList = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu'
    ];
    const bulanList = [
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
      'Desember'
    ];
    final hari = hariList[now.weekday - 1];
    final tanggal =
        '$hari, ${now.day.toString().padLeft(2, '0')} ${bulanList[now.month]}';

    final isDark = AppColors.isDark(context);

    return _DashboardGlassSurface(
      radius: 20,
      blurSigma: 12,
      enableBlur: true,
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 14.0 : 18.0,
        vertical: isSmallScreen ? 12.0 : 16.0,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _accent.withValues(alpha: isDark ? 0.28 : 0.18),
                  _accent.withValues(alpha: isDark ? 0.12 : 0.06),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _accent.withValues(alpha: isDark ? 0.34 : 0.22),
              ),
            ),
            child: const Icon(Icons.calendar_today_rounded,
                color: _accent, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tanggal,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 12.0 : 14.0,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tidak ada jadwal hari ini',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: isDark ? 0.20 : 0.10),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _accent.withValues(alpha: isDark ? 0.34 : 0.22),
              ),
            ),
            child: const Text(
              'Libur',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceSection(
      AttendanceSummary summary, bool isSmallScreen) {
    final isDark = AppColors.isDark(context);
    final isWide = MediaQuery.of(context).size.width > 640;

    if (ThemeController.instance.isV2) {
      // ==================== BENTO GRID GLASS V2 ====================
      final persentaseHadir = summary.persentaseKehadiran;
      final progressValue = summary.rasioKehadiran;

      return _DashboardGlassSurface(
        radius: 24,
        blurSigma: 18,
        padding: const EdgeInsets.all(14),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Bento Hero Card (Gauge Stat)
              Expanded(
                flex: isWide ? 4 : 5,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_navy, Color(0xFF0284C7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.26),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _navy.withValues(alpha: 0.26),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: isSmallScreen ? 54 : 64,
                            height: isSmallScreen ? 54 : 64,
                            child: CircularProgressIndicator(
                              value: progressValue,
                              strokeWidth: 6,
                              strokeCap: StrokeCap.round,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.20),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                  Colors.white),
                            ),
                          ),
                          Text(
                            '$persentaseHadir%',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isSmallScreen ? 14 : 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Tingkat Kehadiran',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: isSmallScreen ? 9.5 : 11.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Right Column Stacked Bento Cards
              Expanded(
                flex: isWide ? 7 : 6,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildV2BentoItem(
                      label: 'Hadir',
                      count: summary.hadir,
                      color: const Color(0xFF10B981),
                      badgeTextColor: isDark
                          ? const Color(0xFF6EE7B7)
                          : const Color(0xFF047857),
                      icon: Icons.check_circle_rounded,
                      isSmallScreen: isSmallScreen,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildV2BentoItem(
                      label: 'Telat',
                      count: summary.telat,
                      color: const Color(0xFFF59E0B),
                      badgeTextColor: isDark
                          ? const Color(0xFFFCD34D)
                          : const Color(0xFFB45309),
                      icon: Icons.warning_amber_rounded,
                      isSmallScreen: isSmallScreen,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildV2BentoItem(
                      label: 'Izin',
                      count: summary.izin,
                      color: const Color(0xFFEF4444),
                      badgeTextColor: isDark
                          ? const Color(0xFFFCA5A5)
                          : const Color(0xFFB91C1C),
                      icon: Icons.cancel_rounded,
                      isSmallScreen: isSmallScreen,
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (isSmallScreen) {
      return Column(
        children: [
          _buildStatChips(summary),
          const SizedBox(height: 12),
          _buildBars(summary),
        ],
      );
    } else {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: _buildBars(summary),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 5,
              child: _buildStatChips(summary),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildV2BentoItem({
    required String label,
    required int count,
    required Color color,
    required Color badgeTextColor,
    required IconData icon,
    required bool isSmallScreen,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: isDark
            ? color.withValues(alpha: 0.12)
            : Color.alphaBlend(
                color.withValues(alpha: 0.08),
                Colors.white.withValues(alpha: 0.72),
              ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.28 : 0.24),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: isSmallScreen ? 16 : 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: isSmallScreen ? 11 : 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.22 : 0.15),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: color.withValues(alpha: isDark ? 0.36 : 0.28),
              ),
            ),
            child: Text(
              '$count Hari',
              style: TextStyle(
                color: badgeTextColor,
                fontSize: isSmallScreen ? 9.5 : 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBars(AttendanceSummary summary) {
    final maxVal = [summary.hadir, summary.telat, summary.izin]
        .reduce((a, b) => a > b ? a : b);

    return _DashboardGlassSurface(
      radius: 20,
      blurSigma: 14,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildBar('Hadir', summary.hadir, maxVal, const Color(0xFF27AE60),
              Icons.check_circle_rounded),
          _buildBar('Telat', summary.telat, maxVal, const Color(0xFFF39C12),
              Icons.warning_rounded),
          _buildBar('Izin', summary.izin, maxVal, const Color(0xFFE74C3C),
              Icons.cancel_rounded),
        ],
      ),
    );
  }

  Widget _buildBar(
      String label, int value, int maxVal, Color color, IconData icon) {
    final height = maxVal == 0 ? 8.0 : 12.0 + (value / maxVal) * 70.0;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 32,
              height: height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color.withValues(alpha: 0.7), color],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            if (value > 0)
              Positioned(
                top: 2,
                child: Icon(icon,
                    color: Colors.white.withValues(alpha: 0.9), size: 12),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary(context),
          ),
        ),
        Text(
          '$value',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildStatChips(AttendanceSummary summary) {
    return Column(
      children: [
        _buildStatChip('Hadir', '${summary.hadir} Hari',
            const Color(0xFF27AE60), Icons.check_circle_rounded),
        const SizedBox(height: 8),
        _buildStatChip('Telat', '${summary.telat} Hari',
            const Color(0xFFF39C12), Icons.warning_rounded),
        const SizedBox(height: 8),
        _buildStatChip('Izin', '${summary.izin} Hari', const Color(0xFFE74C3C),
            Icons.cancel_rounded),
      ],
    );
  }

  Widget _buildStatChip(
      String label, String value, Color color, IconData icon) {
    return _DashboardGlassSurface(
      radius: 16,
      blurSigma: 12,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBanner(AttendanceSummary summary, bool isSmallScreen) {
    final isDark = AppColors.isDark(context);

    return _DashboardGlassSurface(
      radius: 18,
      blurSigma: 14,
      lightColors: [
        const Color(0xFFE0F2FE).withValues(alpha: 0.74),
        Colors.white.withValues(alpha: 0.68),
      ],
      darkColors: [
        const Color(0xFF15283C).withValues(alpha: 0.80),
        const Color(0xFF132234).withValues(alpha: 0.74),
      ],
      lightBorderColor: Colors.white.withValues(alpha: 0.90),
      darkBorderColor: _accent.withValues(alpha: 0.28),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openAbsensiDetail,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 12.0 : 16.0,
              vertical: isSmallScreen ? 12.0 : 14.0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_accent, _navy],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.28),
                    ),
                  ),
                  child: const Icon(Icons.info_outline_rounded,
                      color: Colors.white, size: 14),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        !summary.hasData && summary.totalCatatan == 0
                            ? 'Belum ada data absensi periode ${summary.bulanLabel}'
                            : (summary.telat == 0 && summary.izin == 0
                                ? 'Tidak ada Telat & Izin pada ${summary.bulanLabel}'
                                : '${summary.telat} kali Telat dan ${summary.izin} kali Izin · ${summary.bulanLabel}'),
                        style: TextStyle(
                          fontSize: isSmallScreen ? 11.0 : 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        summary.hasData &&
                                summary.telat == 0 &&
                                summary.izin == 0
                            ? 'Kehadiranmu sudah baik, pertahankan terus!'
                            : 'Ketuk untuk melihat rincian keterlambatan per periode',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? const Color(0xFF38BDF8) : _accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Icon(Icons.chevron_right_rounded,
                      color: _accent, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==================== BOTTOM NAVIGATION BAR ====================
  Widget _buildBottomNav(BuildContext context) {
    return ValueListenableBuilder<UiVersion>(
      valueListenable: ThemeController.instance.uiVersion,
      builder: (context, version, _) {
        if (version == UiVersion.v2) {
          return FloatingNavBar(
            currentIndex: _bottomNavIndex,
            onTap: _onBottomNavTap,
            items: const [
              FloatingNavItem(
                icon: Icons.grid_view_rounded,
                selectedIcon: Icons.grid_view_rounded,
                label: 'Beranda',
              ),
              FloatingNavItem(
                icon: Icons.fact_check_outlined,
                selectedIcon: Icons.fact_check_rounded,
                label: 'Kelola Pengaduan',
              ),
              FloatingNavItem(
                icon: Icons.person_outline_rounded,
                selectedIcon: Icons.person_rounded,
                label: 'Profil',
              ),
            ],
          );
        }

        final items = [
          (icon: Icons.home_rounded, index: 0),
          (icon: Icons.fact_check_rounded, index: 1),
          (icon: Icons.person_rounded, index: 2),
        ];

        return SizedBox(
          height: 78,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // Bar putih flat di bawah
              Container(
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 20,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: items
                        .map((it) => Expanded(
                              child: _buildNavItem(
                                icon: it.icon,
                                index: it.index,
                              ),
                            ))
                        .toList(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNavItem({required IconData icon, required int index}) {
    final isActive = _bottomNavIndex == index;

    return Center(
      child: InkWell(
        onTap: () => _onBottomNavTap(index),
        customBorder: const CircleBorder(),
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          offset: isActive ? const Offset(0, -0.28) : Offset.zero,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: isActive ? 52 : 44,
            height: isActive ? 52 : 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isActive
                  ? const LinearGradient(
                      colors: [_accent, _navy],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: _accent.withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              icon,
              color: isActive ? Colors.white : const Color(0xFF9AA5B1),
              size: isActive ? 24 : 22,
            ),
          ),
        ),
      ),
    );
  }
}

// ============ Helper Classes ============ //

class _QuickMenuItem {
  final String label;
  final IconData icon;
  final WidgetBuilder builder;
  const _QuickMenuItem({
    required this.label,
    required this.icon,
    required this.builder,
  });
}

class _QuickMenuCircle extends StatefulWidget {
  final _QuickMenuItem item;
  final VoidCallback onTap;
  final bool isSmallScreen;
  final int index;
  const _QuickMenuCircle({
    required this.item,
    required this.onTap,
    this.isSmallScreen = false,
    this.index = 0,
  });

  @override
  State<_QuickMenuCircle> createState() => _QuickMenuCircleState();
}

class _QuickMenuCircleState extends State<_QuickMenuCircle>
    with SingleTickerProviderStateMixin {
  static const Color _accent = Color(0xFF2E86AB);
  static const Color _navy = Color(0xFF0D2C6E);

  late final AnimationController _entranceCtrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  Timer? _entranceTimer;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _fade = CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOutCubic));

    _entranceTimer = Timer(Duration(milliseconds: 40 * widget.index), () {
      if (mounted) _entranceCtrl.forward();
    });
  }

  @override
  void dispose() {
    _entranceTimer?.cancel();
    _entranceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final iconSize = widget.isSmallScreen ? 18.0 : 25.0;
    final fontSize = widget.isSmallScreen ? 9.5 : 11.0;
    final containerSize = widget.isSmallScreen ? 42.0 : 56.0;
    final cardRadius = ThemeController.instance.isV2 ? 20.0 : 16.0;

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: _pressed ? 0.94 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: _DashboardGlassSurface(
              radius: cardRadius,
              blurSigma: 14,
              padding: EdgeInsets.symmetric(
                horizontal: widget.isSmallScreen ? 6 : 8,
                vertical: widget.isSmallScreen ? 8 : 10,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: containerSize,
                    height: containerSize,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_accent, _navy],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _accent.withValues(alpha: 0.26),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(widget.item.icon,
                        color: Colors.white, size: iconSize),
                  ),
                  SizedBox(height: widget.isSmallScreen ? 7 : 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        widget.item.label,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        style: TextStyle(
                          fontSize: fontSize,
                          fontWeight: FontWeight.w600,
                          height: 1.18,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wadah kartu frosted glass reusable untuk seluruh komponen Beranda.
class _DashboardGlassSurface extends StatelessWidget {
  final Widget child;
  final double radius;
  final double blurSigma;
  final bool enableBlur;
  final EdgeInsetsGeometry? padding;
  final List<Color>? lightColors;
  final List<Color>? darkColors;
  final Color? lightBorderColor;
  final Color? darkBorderColor;

  const _DashboardGlassSurface({
    required this.child,
    this.radius = 20,
    this.blurSigma = 12,
    this.enableBlur = false,
    this.padding,
    this.lightColors,
    this.darkColors,
    this.lightBorderColor,
    this.darkBorderColor,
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
              ? (darkColors ??
                  [
                    const Color(0xFF172235).withValues(alpha: 0.78),
                    const Color(0xFF101829).withValues(alpha: 0.72),
                  ])
              : (lightColors ??
                  [
                    Colors.white.withValues(alpha: 0.80),
                    const Color(0xFFF0F9FF).withValues(alpha: 0.68),
                  ]),
        ),
        border: Border.all(
          color: isDark
              ? (darkBorderColor ?? Colors.white.withValues(alpha: 0.14))
              : (lightBorderColor ?? Colors.white.withValues(alpha: 0.90)),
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
                : const Color(0xFF0D2C6E).withValues(alpha: 0.08),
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