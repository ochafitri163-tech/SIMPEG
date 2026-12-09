import 'package:flutter/material.dart';
import '../../models/pengaduan_model.dart';
import '../../models/pengaduan_service.dart';
import '../../models/user_role.dart';
import '../../widgets/role_guard.dart';
import '../../widgets/pengumuman_card.dart';
import '../shared/detail_pengaduan_screen.dart';
import '../../widgets/glass_ui.dart';
import '../../widgets/role_task_glass.dart';

import '../../theme/app_colors.dart';

enum _SdmClusterFilter {
  semua,
  menungguTindakLanjut,
  selesai,
}

/// Dashboard untuk role SDM — titik akhir alur Pengaduan (tindak lanjut
/// administratif). Data & aksi terhubung ke Supabase lewat
/// [PengaduanService.untukRoleSebagaiObjek] & [PengaduanService.sdmSelesaikan].
class DashboardSdmScreen extends StatefulWidget {
  final AppUser user;
  final bool showBackButton;
  const DashboardSdmScreen({
    super.key,
    required this.user,
    this.showBackButton = true,
  });

  @override
  State<DashboardSdmScreen> createState() => _DashboardSdmScreenState();
}

class _DashboardSdmScreenState extends State<DashboardSdmScreen> {
  static const Color _accent = Color(0xFF2E86AB);

  late Future<List<Pengaduan>> _future;

  /// Cluster filter tab status pengaduan
  _SdmClusterFilter _clusterFilter = _SdmClusterFilter.semua;

  @override
  void initState() {
    super.initState();
    _future = PengaduanService.untukRoleSebagaiObjek(UserRole.sdm);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        periksaDanTampilkanPopupPengumuman(context, widget.user.role);
      }
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _future = PengaduanService.untukRoleSebagaiObjek(UserRole.sdm);
    });
    await _future;
  }

  Future<void> _bukaDetail(Pengaduan p) async {
    final id = p.supabaseId;
    if (id == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PengaduanDetailScreen(user: widget.user, pengaduanId: id),
      ),
    );
    await _refresh();
  }

  Widget _buildWebOnlyInfoBanner() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassSurface(
        width: double.infinity,
        enableBlur: true,
        borderRadius: 14,
        padding: const EdgeInsets.all(14),
        tintColor: _accent,
        borderColor: _accent.withValues(alpha: 0.28),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.computer_rounded, color: _accent, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Penerbitan SK Sanksi hanya dapat dilakukan melalui Web SIMPEG. '
                'Halaman ini digunakan untuk memantau pengaduan yang menunggu tindak lanjut SDM.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.user.isManajerSdm) {
      return AccessDeniedScreen(user: widget.user);
    }

    return RoleGuard(
      user: widget.user,
      allowedRoles: const [UserRole.sdm],
      child: Scaffold(
        backgroundColor: roleGlassScaffoldBackground(context),
        body: GlassAtmosphere(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 80),
            child: FutureBuilder<List<Pengaduan>>(
              future: _future,
              builder: (context, snapshot) {
                Widget content;

                if (snapshot.connectionState == ConnectionState.waiting) {
                  content = const Padding(
                    padding: EdgeInsets.only(top: 80),
                    child: Center(child: CircularProgressIndicator(color: _accent)),
                  );
                } else if (snapshot.hasError) {
                  content = GlassSurface(
                    width: double.infinity,
                    enableBlur: true,
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Gagal memuat data: ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary(context),
                        fontSize: 13,
                      ),
                    ),
                  );
                } else {
                final semua = List<Pengaduan>.from(snapshot.data ?? [])
                  ..sort((a, b) =>
                      b.tanggalPengaduan.compareTo(a.tanggalPengaduan));
                final menungguAktif =
                    semua.where((p) => p.sdmMenungguTindakLanjut).toList();
                final sdmTerproses = semua
                    .where((p) =>
                        p.sdmMasukClusterMenunggu && !p.sdmMenungguTindakLanjut)
                    .toList();
                final clusterMenungguSdm = [...menungguAktif, ...sdmTerproses];
                final selesai = semua
                    .where((p) =>
                        p.status == PengaduanStatus.selesai ||
                        p.status == PengaduanStatus.arsip)
                    .toList();

                Widget listContent;
                switch (_clusterFilter) {
                  case _SdmClusterFilter.semua:
                    listContent = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSection(
                          'MENUNGGU TINDAK LANJUT SDM (VIA WEB)',
                          menungguAktif,
                          (p) => _bukaDetail(p),
                          'Tidak ada pengaduan yang perlu ditindaklanjuti.',
                          'Lihat Detail',
                        ),
                        if (selesai.isNotEmpty)
                          _buildSection(
                            'PENGADUAN SELESAI',
                            selesai,
                            (p) => _bukaDetail(p),
                            'Belum ada pengaduan selesai.',
                            'Detail',
                          ),
                      ],
                    );
                    break;
                  case _SdmClusterFilter.menungguTindakLanjut:
                    listContent = clusterMenungguSdm.isEmpty
                        ? _buildEmptyState(
                            'Tidak ada pengaduan yang perlu ditindaklanjuti.')
                        : Column(
                            children: clusterMenungguSdm
                                .map((p) => _buildPengaduanCard(
                                    p,
                                    (item) => _bukaDetail(item),
                                    'Lihat Detail'))
                                .toList(),
                          );
                    break;
                  case _SdmClusterFilter.selesai:
                    listContent = selesai.isEmpty
                        ? _buildEmptyState(
                            'Belum ada pengaduan selesai atau diarsipkan.')
                        : Column(
                            children: selesai
                                .map((p) =>
                                    _buildPengaduanCard(p, null, 'Detail'))
                                .toList(),
                          );
                    break;
                }

                content = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWebOnlyInfoBanner(),
                    _buildClusterBar(
                      countSemua: semua.length,
                      countMenunggu: clusterMenungguSdm.length,
                      countSelesai: selesai.length,
                    ),
                    listContent,
                  ],
                );
              }

              return RefreshIndicator(
                onRefresh: _refresh,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopHeader(context),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Transform.translate(
                              offset: const Offset(0, -28),
                              child: _buildProfileCard(
                                snapshot.data
                                        ?.where((p) =>
                                            p.status ==
                                            PengaduanStatus.menungguSdm)
                                        .length ??
                                    0,
                              ),
                            ),
                            const SizedBox(height: 18),
                            content,
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(BuildContext context) => RoleGlassTopHeader(
        user: widget.user,
        notificationRole: UserRole.sdm,
        title: 'Tugas Tindak Lanjut SDM',
        subtitle: 'Pantau pengaduan (Penerbitan SK melalui Web SIMPEG)',
        roleBadge: 'SDM',
        showBackButton: widget.showBackButton,
        showHistoryAndTheme: false,
        onRefresh: _refresh,
      );

  Widget _buildEmptyState(String text) => RoleGlassEmptyState(text: text);

  Widget _buildClusterBar({
    required int countSemua,
    required int countMenunggu,
    required int countSelesai,
  }) {
    return RoleGlassClusterBar<_SdmClusterFilter>(
      selected: _clusterFilter,
      onSelected: (filter) => setState(() => _clusterFilter = filter),
      items: [
        RoleClusterChipItem(
          value: _SdmClusterFilter.semua,
          label: 'Semua',
          count: countSemua,
          icon: Icons.grid_view_rounded,
        ),
        RoleClusterChipItem(
          value: _SdmClusterFilter.menungguTindakLanjut,
          label: 'Menunggu SK Sanksi',
          count: countMenunggu,
          icon: Icons.pending_actions_rounded,
        ),
        RoleClusterChipItem(
          value: _SdmClusterFilter.selesai,
          label: 'Selesai & Arsip',
          count: countSelesai,
          icon: Icons.task_alt_rounded,
        ),
      ],
    );
  }

  Widget _buildSection(
    String title,
    List<Pengaduan> items,
    Future<void> Function(Pengaduan) onAksi,
    String emptyText,
    String tombolLabel,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RoleGlassSectionTitle(title: title),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildEmptyState(emptyText),
          )
        else
          ...items.map((p) => _buildPengaduanCard(p, onAksi, tombolLabel)),
        const SizedBox(height: 14),
      ],
    );
  }

  /// Kartu kaca profil pengguna yang "mengambang" di atas header navy —
  /// menjaga tema konsisten dengan dashboard role lain.
  Widget _buildProfileCard(int jumlah) => RoleGlassProfileCard(
        user: widget.user,
        roleLabel: widget.user.role.label,
        count: jumlah,
        countLabel: 'Perlu Aksi',
      );

  Widget _buildPengaduanCard(Pengaduan p,
      Future<void> Function(Pengaduan)? onAksi, String tombolLabel) {
    return RoleGlassPengaduanCard(
      pengaduan: p,
      user: widget.user,
      showTerbuktiBadge: p.isTerbukti,
      actionLabel: tombolLabel,
      onAksi: onAksi == null ? null : () => onAksi(p),
    );
  }
}
