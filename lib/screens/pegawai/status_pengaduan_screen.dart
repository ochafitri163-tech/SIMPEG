import 'dart:ui';

import 'package:flutter/material.dart';
import '../../models/pengaduan_model.dart';
import '../../models/pengaduan_service.dart';
import '../../models/user_role.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';
import '../shared/detail_pengaduan_screen.dart';
import '../shared/riwayat_pengaduan_screen.dart';
import '../shared/surat_detail_pengaduan_screen.dart';
import '../dirut/dashboard_dirut_screen.dart';
import '../kadiv/dashboard_kadiv_screen.dart';
import '../kspi/dashboard_kspi_screen.dart';
import '../tpdpk/dashboard_tpdpk_screen.dart';
import '../sdm/dashboard_sdm_screen.dart';
import '../../theme/app_colors.dart';

enum _KelolaPengaduanCluster {
  semua,
  verifikasi,
  ditinjau,
  investigasi,
  tindakLanjut,
  selesai,
  arsip,
}

extension _KelolaPengaduanClusterX on _KelolaPengaduanCluster {
  String get label {
    switch (this) {
      case _KelolaPengaduanCluster.semua:
        return 'Semua';
      case _KelolaPengaduanCluster.verifikasi:
        return 'Menunggu Verifikasi';
      case _KelolaPengaduanCluster.ditinjau:
        return 'Ditinjau SPI/Dirut';
      case _KelolaPengaduanCluster.investigasi:
        return 'Investigasi';
      case _KelolaPengaduanCluster.tindakLanjut:
        return 'Tindak Lanjut & Sanksi';
      case _KelolaPengaduanCluster.selesai:
        return 'Selesai';
      case _KelolaPengaduanCluster.arsip:
        return 'Diarsipkan';
    }
  }

  IconData get icon {
    switch (this) {
      case _KelolaPengaduanCluster.semua:
        return Icons.grid_view_rounded;
      case _KelolaPengaduanCluster.verifikasi:
        return Icons.hourglass_top_rounded;
      case _KelolaPengaduanCluster.ditinjau:
        return Icons.fact_check_rounded;
      case _KelolaPengaduanCluster.investigasi:
        return Icons.search_rounded;
      case _KelolaPengaduanCluster.tindakLanjut:
        return Icons.gavel_rounded;
      case _KelolaPengaduanCluster.selesai:
        return Icons.task_alt_rounded;
      case _KelolaPengaduanCluster.arsip:
        return Icons.archive_rounded;
    }
  }

  bool cocok(Pengaduan p) {
    switch (this) {
      case _KelolaPengaduanCluster.semua:
        return true;
      case _KelolaPengaduanCluster.verifikasi:
        return p.status == PengaduanStatus.menungguKadiv ||
            p.status == PengaduanStatus.menungguVerifikasiKadiv;
      case _KelolaPengaduanCluster.ditinjau:
        return p.status == PengaduanStatus.reviewKspi ||
            p.status == PengaduanStatus.menungguDirutTahap1 ||
            p.status == PengaduanStatus.menungguPilihEksekutor ||
            p.status == PengaduanStatus.menungguReviewKspi;
      case _KelolaPengaduanCluster.investigasi:
        return p.status == PengaduanStatus.menungguInvestigasi ||
            p.status == PengaduanStatus.investigasiBerjalan ||
            p.status == PengaduanStatus.revisiInvestigasi ||
            p.status == PengaduanStatus.peninjauanKembali;
      case _KelolaPengaduanCluster.tindakLanjut:
        return p.status == PengaduanStatus.menungguDirutTahap2 ||
            p.status == PengaduanStatus.menungguDirutTahap3 ||
            p.status == PengaduanStatus.menungguPilihEksekutorTindakLanjut ||
            p.status == PengaduanStatus.tindakLanjutBerjalan ||
            p.status == PengaduanStatus.tindakLanjut ||
            p.status == PengaduanStatus.menungguSdm;
      case _KelolaPengaduanCluster.selesai:
        return p.status == PengaduanStatus.selesai;
      case _KelolaPengaduanCluster.arsip:
        return p.status == PengaduanStatus.arsip ||
            p.status == PengaduanStatus.ditolakDirektur;
    }
  }
}

class StatusPengaduanScreen extends StatefulWidget {
  final AppUser user;
  final bool showBackButton;
  const StatusPengaduanScreen({
    super.key,
    required this.user,
    this.showBackButton = true,
  });

  @override
  State<StatusPengaduanScreen> createState() => _StatusPengaduanScreenState();
}

class _StatusPengaduanScreenState extends State<StatusPengaduanScreen> {
  static const Color navy = Color(0xFF0D2C6E);
  static const Color accent = Color(0xFF2E86AB);
  Color get labelDark => AppColors.textPrimary(context);
  Color get hintGrey => AppColors.textSecondary(context);

  BoxDecoration _glassSubDecoration(
    BuildContext context, {
    Color? tint,
    Color? borderColor,
    double radius = 12,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = tint != null
        ? tint.withValues(alpha: isDark ? 0.16 : 0.09)
        : (isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.white.withValues(alpha: 0.62));
    final Color border = borderColor ??
        (tint != null
            ? tint.withValues(alpha: isDark ? 0.30 : 0.22)
            : (isDark
                ? Colors.white.withValues(alpha: 0.11)
                : Colors.white.withValues(alpha: 0.85)));
    return BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border),
    );
  }

  bool _isAuthorizedUser(AppUser user) {
    if (user.role == UserRole.direktur ||
        user.role == UserRole.kspi ||
        user.role == UserRole.tpdpk ||
        user.role == UserRole.kadivKategori) {
      return true;
    }
    // Tugas Tindak Lanjut SDM hanya untuk Manajer SDM (NIK 1711254)
    if (user.isManajerSdm) return true;

    final nik = user.nik.trim();
    final name = user.name.toLowerCase();
    if (nik == '1711161' || name.contains('dodi')) return true;
    if (nik == '1711251' || name.contains('nurkhuliyah') || name.contains('nukhuliyah')) return true;
    if (nik == '1711571' || name.contains('ghani')) return true;
    return false;
  }

  Widget _getRoleTasksPage(AppUser user) {
    switch (user.role) {
      case UserRole.kadivKategori:
        return DashboardKadivScreen(user: user, showBackButton: true);
      case UserRole.kspi:
        return DashboardKspiScreen(user: user, showBackButton: true);
      case UserRole.tpdpk:
        return DashboardTpdpkScreen(user: user, showBackButton: true);
      case UserRole.direktur:
        return DashboardDirutScreen(user: user, showBackButton: true);
      case UserRole.sdm:
        if (user.isManajerSdm) {
          return DashboardSdmScreen(user: user, showBackButton: true);
        }
        return StatusPengaduanScreen(user: user, showBackButton: true);
      default:
        if (user.nik == '1711161' || user.name.toLowerCase().contains('dodi')) {
          return DashboardTpdpkScreen(user: user, showBackButton: true);
        }
        if (user.nik == '1711251' || user.nik == '1711571' ||
            user.name.toLowerCase().contains('ghani') ||
            user.name.toLowerCase().contains('nurkhuliyah') ||
            user.name.toLowerCase().contains('nukhuliyah')) {
          return DashboardKadivScreen(user: user, showBackButton: true);
        }
        if (user.isManajerSdm) {
          return DashboardSdmScreen(user: user, showBackButton: true);
        }
        return StatusPengaduanScreen(user: user, showBackButton: true);
    }
  }

  int _getStageIndex(PengaduanStatus status) {
    switch (status) {
      case PengaduanStatus.menungguKadiv:
      case PengaduanStatus.menungguVerifikasiKadiv:
        return 1;
      case PengaduanStatus.menungguDirutTahap1:
      case PengaduanStatus.menungguPilihEksekutor:
      case PengaduanStatus.reviewKspi:
      case PengaduanStatus.menungguReviewKspi:
        return 2;
      case PengaduanStatus.investigasiBerjalan:
      case PengaduanStatus.menungguInvestigasi:
      case PengaduanStatus.revisiInvestigasi:
      case PengaduanStatus.peninjauanKembali:
      case PengaduanStatus.menungguDirutTahap2:
      case PengaduanStatus.menungguDirutTahap3:
      case PengaduanStatus.menungguPilihEksekutorTindakLanjut:
      case PengaduanStatus.tindakLanjutBerjalan:
      case PengaduanStatus.tindakLanjut:
      case PengaduanStatus.menungguSdm:
        return 3;
      case PengaduanStatus.selesai:
      case PengaduanStatus.arsip:
      case PengaduanStatus.ditolakDirektur:
        return 4;
    }
  }

  Widget _buildProgressStepper(Pengaduan p, bool isSmallScreen) {
    final currentStage = _getStageIndex(p.status);
    final isArsip = p.status == PengaduanStatus.arsip;
    final isDitolak = p.status == PengaduanStatus.ditolakDirektur;

    final stages = [
      (label: 'Diajukan', icon: Icons.send_rounded),
      (label: 'Diverifikasi', icon: Icons.fact_check_rounded),
      (label: 'Diproses', icon: Icons.autorenew_rounded),
      (
        label: isArsip
            ? 'Arsip'
            : (isDitolak ? 'Ditolak' : 'Selesai'),
        icon: isArsip
            ? Icons.archive_rounded
            : (isDitolak ? Icons.cancel_rounded : Icons.check_circle_rounded),
      ),
    ];

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: _glassSubDecoration(
        context,
        radius: 14,
        borderColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.white.withValues(alpha: 0.10)
            : accent.withValues(alpha: 0.14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Progres Pengaduan',
            style: TextStyle(
              fontSize: isSmallScreen ? 10.5 : 11.5,
              fontWeight: FontWeight.bold,
              color: labelDark,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(stages.length, (index) {
              final stageNum = index + 1;
              final isCompleted = stageNum < currentStage ||
                  (stageNum == currentStage && currentStage == 4 && !isArsip && !isDitolak);
              final isTerminalNeutralOrRejected =
                  stageNum == 4 && currentStage == 4 && (isArsip || isDitolak);
              final isCurrent = stageNum == currentStage && currentStage < 4;
              final color = isArsip && stageNum == 4
                  ? const Color(0xFF7F8C8D)
                  : (isDitolak && stageNum == 4
                      ? const Color(0xFFE74C3C)
                      : (isCompleted
                          ? const Color(0xFF27AE60)
                          : (isCurrent ? accent : hintGrey.withValues(alpha: 0.4))));

              final isLast = index == stages.length - 1;

              return Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: isSmallScreen ? 22 : 26,
                            height: isSmallScreen ? 22 : 26,
                            decoration: BoxDecoration(
                              color: isCompleted || isCurrent || isTerminalNeutralOrRejected
                                  ? color
                                  : Colors.transparent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: color,
                                width: isCurrent ? 2 : 1.5,
                              ),
                            ),
                            child: Icon(
                              isCompleted ? Icons.check_rounded : stages[index].icon,
                              size: isSmallScreen ? 12 : 14,
                              color: isCompleted || isCurrent || isTerminalNeutralOrRejected
                                  ? Colors.white
                                  : color,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            stages[index].label,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 8.5 : 9.5,
                              fontWeight: isCurrent || isCompleted || isTerminalNeutralOrRejected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isCurrent || isCompleted || isTerminalNeutralOrRejected
                                  ? labelDark
                                  : hintGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isLast)
                      Container(
                        height: 2,
                        width: isSmallScreen ? 10 : 16,
                        margin: const EdgeInsets.only(bottom: 12),
                        color: stageNum < currentStage ? const Color(0xFF27AE60) : hintGrey.withValues(alpha: 0.25),
                      ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  final _searchController = TextEditingController();
  String _query = '';

  _KelolaPengaduanCluster _clusterFilter = _KelolaPengaduanCluster.semua;
  Set<PengaduanStatus> _filterStatus = {};
  String? _filterCabang;
  DateTimeRange? _filterTanggal;

  /// ID pengaduan yang riwayatnya sedang ditampilkan (expand) di kartu.
  final Set<int> _riwayatTerbuka = {};

  /// Cache riwayat status per pengaduan supaya tidak fetch ulang setiap
  /// kali kartu di-expand/collapse.
  final Map<int, Future<Pengaduan?>> _riwayatCache = {};

  late Future<List<Pengaduan>> _pengaduanFuture;

  @override
  void initState() {
    super.initState();
    _pengaduanFuture =
        PengaduanService.punyaSayaSebagaiObjek(nik: widget.user.nik);
  }

  Future<void> _refresh() async {
    setState(() {
      _pengaduanFuture =
          PengaduanService.punyaSayaSebagaiObjek(nik: widget.user.nik);
    });
    await _pengaduanFuture;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Pengaduan> _filter(List<Pengaduan> semua) {
    return semua.where((p) {
      final q = _query.trim().toLowerCase();
      final matchQuery = q.isEmpty ||
          p.nomorPengaduan.toLowerCase().contains(q) ||
          p.judul.toLowerCase().contains(q) ||
          p.kategori.toLowerCase().contains(q);

      final matchStatus =
          _filterStatus.isEmpty || _filterStatus.contains(p.status);

      final matchCabang = _filterCabang == null || p.cabang == _filterCabang;

      final matchTanggal = _filterTanggal == null ||
          (!p.tanggalPengaduan.isBefore(_filterTanggal!.start) &&
              !p.tanggalPengaduan
                  .isAfter(_filterTanggal!.end.add(const Duration(days: 1))));

      final matchCluster = _clusterFilter == _KelolaPengaduanCluster.semua ||
          _clusterFilter.cocok(p);

      return matchQuery && matchStatus && matchCabang && matchTanggal && matchCluster;
    }).toList()
      ..sort((a, b) => b.tanggalPengaduan.compareTo(a.tanggalPengaduan));
  }

  List<String> _daftarCabang(List<Pengaduan> semua) {
    final set = semua.map((p) => p.cabang).toSet();
    return set.toList()..sort();
  }

  bool get _adaFilterAktif =>
      _clusterFilter != _KelolaPengaduanCluster.semua ||
      _filterStatus.isNotEmpty ||
      _filterCabang != null ||
      _filterTanggal != null;

  Future<void> _openFilterSheet(List<Pengaduan> semua) async {
    var tempStatus = {..._filterStatus};
    var tempCabang = _filterCabang;
    var tempTanggal = _filterTanggal;

    await showGlassStatefulSheet<void>(
      context: context,
      padding: EdgeInsets.fromLTRB(
        MediaQuery.of(context).size.width < 400 ? 16 : 20,
        12,
        MediaQuery.of(context).size.width < 400 ? 16 : 20,
        20,
      ),
      builder: (sheetCtx, setSheetState) {
        final isSmallScreen = MediaQuery.of(sheetCtx).size.width < 400;
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GlassSheetDragHandle(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Filter Pengaduan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : navy,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setSheetState(() {
                        tempStatus = {};
                        tempCabang = null;
                        tempTanggal = null;
                      });
                    },
                    child: Text(
                      'Reset',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: hintGrey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Status',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: labelDark,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PengaduanStatus.values.map((s) {
                  final selected = tempStatus.contains(s);
                  return FilterChip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    labelPadding:
                        EdgeInsets.symmetric(horizontal: isSmallScreen ? 4 : 6),
                    label: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(sheetCtx).size.width -
                            (isSmallScreen ? 76 : 96),
                      ),
                      child: Text(
                        s.label,
                        softWrap: true,
                        style: TextStyle(
                          fontSize: isSmallScreen ? 10.5 : 11.5,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : s.color,
                        ),
                      ),
                    ),
                    selected: selected,
                    onSelected: (v) {
                      setSheetState(() {
                        if (v) {
                          tempStatus.add(s);
                        } else {
                          tempStatus.remove(s);
                        }
                      });
                    },
                    selectedColor: s.color,
                    backgroundColor: s.color.withValues(
                      alpha: isDark ? 0.16 : 0.10,
                    ),
                    checkmarkColor: Colors.white,
                    side: BorderSide(color: s.color.withValues(alpha: 0.3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Text(
                'Cabang',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: labelDark,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _daftarCabang(semua).map((c) {
                  final selected = tempCabang == c;
                  return ChoiceChip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    labelPadding:
                        EdgeInsets.symmetric(horizontal: isSmallScreen ? 4 : 6),
                    label: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(sheetCtx).size.width -
                            (isSmallScreen ? 76 : 96),
                      ),
                      child: Text(
                        c,
                        softWrap: true,
                        style: TextStyle(
                          fontSize: isSmallScreen ? 10.5 : 11.5,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : labelDark,
                        ),
                      ),
                    ),
                    selected: selected,
                    onSelected: (v) {
                      setSheetState(() {
                        tempCabang = v ? c : null;
                      });
                    },
                    selectedColor: accent,
                    backgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.07)
                        : Colors.white.withValues(alpha: 0.65),
                    side: BorderSide(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : AppColors.divider(sheetCtx),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Text(
                'Rentang Tanggal',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: labelDark,
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final now = DateTime.now();
                  final range = await showDateRangePicker(
                    context: sheetCtx,
                    firstDate: DateTime(now.year - 2),
                    lastDate: DateTime(now.year + 1),
                    initialDateRange: tempTanggal,
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: isDark
                              ? ColorScheme.dark(
                                  primary: accent,
                                  onPrimary: Colors.white,
                                  onSurface: labelDark,
                                )
                              : ColorScheme.light(
                                  primary: accent,
                                  onPrimary: Colors.white,
                                  onSurface: labelDark,
                                ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (range != null) {
                    setSheetState(() => tempTanggal = range);
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: _glassSubDecoration(sheetCtx, radius: 12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.date_range_rounded,
                        size: 18,
                        color: accent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tempTanggal == null
                              ? 'Pilih rentang tanggal'
                              : '${formatTanggalIndonesia(tempTanggal!.start)}  —  ${formatTanggalIndonesia(tempTanggal!.end)}',
                          style: TextStyle(
                            fontSize: isSmallScreen ? 11.0 : 12.0,
                            fontWeight: FontWeight.w600,
                            color: tempTanggal == null ? hintGrey : labelDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _filterStatus = tempStatus;
                      _filterCabang = tempCabang;
                      _filterTanggal = tempTanggal;
                    });
                    Navigator.pop(sheetCtx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Terapkan Filter',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0A101B) : const Color(0xFFF3F8FD),
      resizeToAvoidBottomInset: false,
      body: GlassAtmosphere(
        child: FutureBuilder<List<Pengaduan>>(
          future: _pengaduanFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader(isSmallScreen)),
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(color: accent),
                    ),
                  ),
                ],
              );
            }

            if (snapshot.hasError) {
              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader(isSmallScreen)),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: GlassSurface(
                          enableBlur: true,
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Gagal memuat pengaduan: ${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: hintGrey, fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            final semua = snapshot.data ?? [];
            final items = _filter(semua);

            return RefreshIndicator(
              color: accent,
              onRefresh: _refresh,
              child: CustomScrollView(
                // Header & ringkasan ikut scroll bersama konten (tidak sticky),
                // sesuai permintaan — cukup taruh di dalam CustomScrollView
                // sebagai sliver biasa, bukan lagi Column tetap di luar list.
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader(isSmallScreen)),
                  SliverToBoxAdapter(
                    child: _buildClusterBar(semua, isSmallScreen),
                  ),
                  SliverToBoxAdapter(
                    child: _buildRingkasanBar(items.length, semua, isSmallScreen),
                  ),
                  if (items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        message: _adaFilterAktif
                            ? 'Tidak ada pengaduan yang cocok dengan filter ini.'
                            : 'Belum ada pengaduan yang cocok dengan pencarian.',
                        icon: Icons.fact_check_outlined,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        isSmallScreen ? 16.0 : 20.0,
                        4,
                        isSmallScreen ? 16.0 : 20.0,
                        24,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            if (index.isOdd) {
                              return const SizedBox(height: 12);
                            }
                            final itemIndex = index ~/ 2;
                            return _buildPengaduanCard(
                                items[itemIndex], isSmallScreen);
                          },
                          childCount: items.isEmpty ? 0 : items.length * 2 - 1,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRingkasanBar(
      int jumlah, List<Pengaduan> semua, bool isSmallScreen) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isSmallScreen ? 16 : 20,
        8,
        isSmallScreen ? 16 : 20,
        _adaFilterAktif ? 8 : 14,
      ),
      child: GlassSurface(
        width: double.infinity,
        borderRadius: 20,
        blurSigma: 14,
        enableBlur: true,
        padding: EdgeInsets.all(isSmallScreen ? 14 : 16),
        child: Column(
          children: [
            Row(
              children: [
                GlassIconBox(
                  icon: Icons.assignment_turned_in_outlined,
                  color: accent,
                  size: isSmallScreen ? 42 : 46,
                  iconSize: 22,
                  borderRadius: 14,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$jumlah pengaduan',
                        style: TextStyle(
                          color: labelDark,
                          fontSize: isSmallScreen ? 14 : 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _adaFilterAktif
                            ? 'Hasil berdasarkan filter aktif'
                            : 'Ditemukan pada riwayatmu',
                        style: TextStyle(
                          color: hintGrey,
                          fontSize: isSmallScreen ? 10.5 : 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_adaFilterAktif)
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _clusterFilter = _KelolaPengaduanCluster.semua;
                      _filterStatus = {};
                      _filterCabang = null;
                      _filterTanggal = null;
                    }),
                    icon: const Icon(Icons.close_rounded, size: 15),
                    label: const Text('Reset'),
                    style: TextButton.styleFrom(
                      foregroundColor: accent,
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            if (_adaFilterAktif) ...[
              const SizedBox(height: 12),
              Divider(height: 1, color: AppColors.divider(context)),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (_clusterFilter != _KelolaPengaduanCluster.semua)
                      _buildFilterChipAktif(
                        label: 'Proses: ${_clusterFilter.label}',
                        color: navy,
                        onRemove: () => setState(() =>
                            _clusterFilter = _KelolaPengaduanCluster.semua),
                      ),
                    for (final s in _filterStatus)
                      _buildFilterChipAktif(
                        label: s.label,
                        color: s.color,
                        onRemove: () =>
                            setState(() => _filterStatus.remove(s)),
                      ),
                    if (_filterCabang != null)
                      _buildFilterChipAktif(
                        label: _filterCabang!,
                        color: accent,
                        onRemove: () =>
                            setState(() => _filterCabang = null),
                      ),
                    if (_filterTanggal != null)
                      _buildFilterChipAktif(
                        label:
                            '${formatTanggalIndonesia(_filterTanggal!.start)} — ${formatTanggalIndonesia(_filterTanggal!.end)}',
                        color: navy,
                        onRemove: () =>
                            setState(() => _filterTanggal = null),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildClusterBar(List<Pengaduan> semua, bool isSmallScreen) {
    int countFor(_KelolaPengaduanCluster c) => semua.where(c.cocok).length;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isSmallScreen ? 16 : 20,
        14,
        isSmallScreen ? 16 : 20,
        2,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: _KelolaPengaduanCluster.values.map((c) {
            final isSelected = _clusterFilter == c;
            final count = countFor(c);
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => setState(() => _clusterFilter = c),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isSelected
                          ? [const Color(0xFF163D8E), navy]
                          : (isDark
                              ? [
                                  const Color(0xFF1A253A).withValues(alpha: 0.78),
                                  const Color(0xFF121A2B).withValues(alpha: 0.66),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.84),
                                  Colors.white.withValues(alpha: 0.64),
                                ]),
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.25)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : Colors.white.withValues(alpha: 0.92)),
                      width: 1.1,
                    ),
                    boxShadow: [
                      if (isSelected)
                        BoxShadow(
                          color: navy.withValues(alpha: 0.26),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      else
                        BoxShadow(
                          color: isDark
                              ? Colors.black.withValues(alpha: 0.20)
                              : const Color(0xFF0D2C6E).withValues(alpha: 0.04),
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
                        color: isSelected ? Colors.white : hintGrey,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        c.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected ? Colors.white : labelDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: isSelected
                            ? BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(8),
                              )
                            : _glassSubDecoration(context, radius: 8),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : hintGrey,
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

  Widget _buildFilterChipAktif({
    required String label,
    required Color color,
    required VoidCallback onRemove,
  }) {
    return Container(
      padding: const EdgeInsets.only(left: 10, right: 6, top: 5, bottom: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onRemove,
            child: Icon(Icons.close_rounded, size: 14, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isSmallScreen) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Widget actionButton({
      required IconData icon,
      required String tooltip,
      required VoidCallback onTap,
      bool active = false,
    }) {
      return Tooltip(
        message: tooltip,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(13),
                child: Container(
                  width: isSmallScreen ? 38 : 42,
                  height: isSmallScreen ? 38 : 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active
                        ? accent.withValues(alpha: 0.90)
                        : Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.20),
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: isSmallScreen ? 18 : 20,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        isSmallScreen ? 16 : 20,
        MediaQuery.of(context).padding.top + (isSmallScreen ? 10 : 14),
        isSmallScreen ? 16 : 20,
        isSmallScreen ? 18 : 22,
      ),
      decoration: BoxDecoration(
        color: navy,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (widget.showBackButton) ...[
                actionButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Kembali',
                  onTap: () => Navigator.maybePop(context),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmallScreen ? 8 : 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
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
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: isSmallScreen ? 8 : 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_isAuthorizedUser(widget.user)) ...[
                const SizedBox(width: 8),
                actionButton(
                  icon: Icons.fact_check_rounded,
                  tooltip: 'Tugas',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _getRoleTasksPage(widget.user),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              actionButton(
                icon: Icons.history_rounded,
                tooltip: 'Riwayat Pengaduan',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RiwayatPengaduanScreen(user: widget.user),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: isSmallScreen ? 14 : 16),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(isSmallScreen ? 12 : 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: isSmallScreen ? 44 : 48,
                  height: isSmallScreen ? 44 : 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.22),
                        Colors.white.withValues(alpha: 0.08),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.30),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.assignment_outlined,
                    color: Colors.white,
                    size: isSmallScreen ? 22 : 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Kelola Pengaduan',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isSmallScreen ? 17 : 19,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Pantau perkembangan dan riwayat pengaduanmu',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: isSmallScreen ? 10.5 : 11.5,
                          height: 1.3,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: isSmallScreen ? 14 : 16),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: Container(
                      height: isSmallScreen ? 44 : 48,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? [
                                  const Color(0xFF1A253A)
                                      .withValues(alpha: 0.80),
                                  const Color(0xFF121A2B)
                                      .withValues(alpha: 0.72),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.90),
                                  const Color(0xFFF0F9FF)
                                      .withValues(alpha: 0.78),
                                ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.16)
                              : Colors.white.withValues(alpha: 0.92),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                    children: [
                      Icon(Icons.search_rounded, color: hintGrey, size: 20),
                      const SizedBox(width: 9),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) =>
                              setState(() => _query = value),
                          style: TextStyle(
                            color: labelDark,
                            fontSize: isSmallScreen ? 12 : 13,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Cari nomor, judul, atau kategori',
                            hintStyle: TextStyle(
                              color: hintGrey,
                              fontSize: isSmallScreen ? 11 : 12,
                            ),
                            border: InputBorder.none,
                            isCollapsed: true,
                          ),
                        ),
                      ),
                      if (_query.isNotEmpty)
                        InkWell(
                          onTap: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: hintGrey,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              ),
              ),
              const SizedBox(width: 8),
              actionButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Muat ulang',
                onTap: () async {
                  await _refresh();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Status pengaduan dimuat ulang.'),
                        backgroundColor: accent,
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        margin: const EdgeInsets.all(16),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 8),
              FutureBuilder<List<Pengaduan>>(
                future: _pengaduanFuture,
                builder: (context, snapshot) {
                  final active = _adaFilterAktif;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      actionButton(
                        icon: Icons.tune_rounded,
                        tooltip: 'Filter pengaduan',
                        active: active,
                        onTap: () => _openFilterSheet(
                            snapshot.data ?? const <Pengaduan>[]),
                      ),
                      if (active)
                        Positioned(
                          top: 2,
                          right: 2,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Colors.amber,
                              shape: BoxShape.circle,
                              border: Border.all(color: navy, width: 1.5),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Ringkasan riwayat status pengaduan (timeline sederhana) yang
  /// ditampilkan inline di kartu Status Pengaduan pelapor — supaya
  /// pelapor bisa melihat perjalanan pengaduannya tanpa perlu membuka
  /// halaman detail.
  Widget _buildRiwayatRingkas(
      List<StatusHistoryEntry> riwayat, bool isSmallScreen) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: _glassSubDecoration(context, radius: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < riwayat.length; i++)
            Padding(
              padding:
                  EdgeInsets.only(bottom: i == riwayat.length - 1 ? 0 : 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        margin: const EdgeInsets.only(top: 3),
                        decoration: BoxDecoration(
                          color: riwayat[i].status.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      if (i != riwayat.length - 1)
                        Container(
                          width: 2,
                          height: 34,
                          color: AppColors.divider(context),
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          riwayat[i].aksi,
                          style: TextStyle(
                            fontSize: isSmallScreen ? 11.5 : 12.5,
                            fontWeight: FontWeight.w700,
                            color: labelDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${riwayat[i].oleh} · ${formatTanggalJam(riwayat[i].tanggal)}',
                          style: TextStyle(fontSize: 10.5, color: hintGrey),
                        ),
                        if ((riwayat[i].keterangan ?? '')
                            .trim()
                            .isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            riwayat[i].keterangan!.trim(),
                            style: TextStyle(
                                fontSize: 11, color: labelDark, height: 1.3),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  IconData _iconForKategori(String kategori) {
    final k = kategori.toLowerCase();
    if (k.contains('fasilitas')) return Icons.build_circle_rounded;
    if (k.contains('rekan')) return Icons.groups_rounded;
    if (k.contains('atasan')) return Icons.supervisor_account_rounded;
    if (k.contains('gaji') ||
        k.contains('tunjangan') ||
        k.contains('insentif')) {
      return Icons.payments_rounded;
    }
    if (k.contains('kekerasan') || k.contains('pelecehan')) {
      return Icons.shield_rounded;
    }
    if (k.contains('disiplin')) return Icons.gavel_rounded;
    if (k.contains('lingkungan')) return Icons.eco_rounded;
    return Icons.report_gmailerrorred_rounded;
  }

  Widget _buildPengaduanCard(Pengaduan p, bool isSmallScreen) {
    final int? id = p.supabaseId;
    final bool riwayatTerbuka = id != null && _riwayatTerbuka.contains(id);

    void bukaDetail() {
      if (id == null) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PengaduanDetailScreen(
            user: widget.user,
            pengaduanId: id,
          ),
        ),
      );
    }

    void bukaSurat() {
      if (id == null) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SuratDetailPengaduanScreen(
            user: widget.user,
            pengaduanId: id,
            initialPengaduan: p,
          ),
        ),
      );
    }

    return GlassSurface(
      width: double.infinity,
      borderRadius: 22,
      blurSigma: 14,
      enableBlur: true,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Material(
          color: Colors.transparent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      p.status.color,
                      p.status.color.withValues(alpha: 0.45),
                    ],
                  ),
                ),
              ),
              InkWell(
                onTap: bukaDetail,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    isSmallScreen ? 14 : 17,
                    isSmallScreen ? 14 : 17,
                    isSmallScreen ? 14 : 17,
                    13,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: _glassSubDecoration(
                              context,
                              tint: p.status.color,
                              borderColor:
                                  p.status.color.withValues(alpha: 0.26),
                              radius: 20,
                            ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: p.status.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                p.status.label,
                                style: TextStyle(
                                  color: p.status.color,
                                  fontSize: isSmallScreen ? 10.5 : 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Flexible(
                          child: Text(
                            p.nomorPengaduan,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: hintGrey,
                              fontSize: isSmallScreen ? 9.5 : 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GlassIconBox(
                          icon: _iconForKategori(p.kategori),
                          color: p.status.color,
                          size: isSmallScreen ? 46 : 50,
                          iconSize: isSmallScreen ? 21 : 23,
                          borderRadius: 16,
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.judul,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: labelDark,
                                  fontSize: isSmallScreen ? 15 : 16.5,
                                  height: 1.2,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: _glassSubDecoration(
                                  context,
                                  tint: accent,
                                  borderColor: accent.withValues(alpha: 0.24),
                                  radius: 9,
                                ),
                                child: Text(
                                  p.kategori,
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: isSmallScreen ? 10 : 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      decoration: _glassSubDecoration(context, radius: 12),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 15,
                            color: hintGrey,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              formatTanggalIndonesia(p.tanggalPengaduan),
                              style: TextStyle(
                                color: hintGrey,
                                fontSize: isSmallScreen ? 10.5 : 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildProgressStepper(p, isSmallScreen),
                    if ((p.keteranganTerakhir ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: _glassSubDecoration(
                          context,
                          tint: accent,
                          borderColor: accent.withValues(alpha: 0.24),
                          radius: 12,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.note_alt_outlined, size: 15, color: accent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Catatan: ${p.keteranganTerakhir!.trim()}',
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 10.5 : 11.5,
                                  color: labelDark,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: AppColors.divider(context)),
            InkWell(
              onTap: () {
                if (id == null) return;
                setState(() {
                  if (riwayatTerbuka) {
                    _riwayatTerbuka.remove(id);
                  } else {
                    _riwayatTerbuka.add(id);
                    _riwayatCache.putIfAbsent(
                      id,
                      () => PengaduanService.detailLengkap(id),
                    );
                  }
                });
              },
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 14 : 17,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    const GlassIconBox(
                      icon: Icons.history_rounded,
                      color: accent,
                      size: 32,
                      iconSize: 17,
                      borderRadius: 10,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        riwayatTerbuka
                            ? 'Sembunyikan riwayat'
                            : 'Lihat riwayat pengaduan',
                        style: TextStyle(
                          color: accent,
                          fontSize: isSmallScreen ? 11.5 : 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: riwayatTerbuka ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: accent,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: id != null && riwayatTerbuka
                  ? Padding(
                      padding: EdgeInsets.fromLTRB(
                        isSmallScreen ? 14 : 17,
                        0,
                        isSmallScreen ? 14 : 17,
                        14,
                      ),
                      child: FutureBuilder<Pengaduan?>(
                        future: _riwayatCache[id],
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 18),
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          }
                          if (snapshot.hasError) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                'Gagal memuat riwayat: ${snapshot.error}',
                                style: TextStyle(
                                  color: hintGrey,
                                  fontSize: 11,
                                ),
                              ),
                            );
                          }
                          final riwayat =
                              snapshot.data?.riwayatStatus ?? const [];
                          if (riwayat.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                'Belum ada riwayat status.',
                                style: TextStyle(
                                  color: hintGrey,
                                  fontSize: 11.5,
                                ),
                              ),
                            );
                          }
                          return _buildRiwayatRingkas(
                            riwayat,
                            isSmallScreen,
                          );
                        },
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                isSmallScreen ? 14 : 17,
                0,
                isSmallScreen ? 14 : 17,
                isSmallScreen ? 14 : 17,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: bukaSurat,
                      icon: const Icon(Icons.description_outlined, size: 16),
                      label: const Text(
                        'Surat',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).brightness ==
                                Brightness.dark
                            ? const Color(0xFF93C5FD)
                            : navy,
                        backgroundColor: Theme.of(context).brightness ==
                                Brightness.dark
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.white.withValues(alpha: 0.45),
                        side: BorderSide(
                          color: Theme.of(context).brightness ==
                                  Brightness.dark
                              ? Colors.white.withValues(alpha: 0.26)
                              : navy.withValues(alpha: 0.55),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: bukaDetail,
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: const Text(
                        'Detail',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: navy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }

}
