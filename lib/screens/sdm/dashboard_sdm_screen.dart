import 'package:flutter/material.dart';
import '../../models/pengaduan_model.dart';
import '../../models/pengaduan_service.dart';
import '../../models/user_role.dart';
import '../../widgets/role_guard.dart';
import '../../widgets/pengumuman_card.dart';
import '../shared/detail_pengaduan_screen.dart';
import 'terbitkan_sk_screen.dart';
import '../../widgets/konfirmasi_dialog.dart';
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
  static const Color _navy = Color(0xFF0D2C6E);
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

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 13)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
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

  Future<T?> _openSheet<T>(
      Widget Function(BuildContext, void Function(void Function())) builder) {
    return showGlassStatefulSheet<T>(
      context: context,
      builder: builder,
    );
  }

  Widget _grip() => const GlassSheetDragHandle();

  // ---------- Selesaikan tindak lanjut administratif (via SK Sanksi) ----------
  // Tombol "Selesaikan" pada kartu pengaduan langsung membuka form
  // Terbitkan SK Sanksi dengan data pengaduan (NIK, nama, golongan,
  // ringkasan) sudah terisi otomatis. Saat SK diterbitkan di sana,
  // [SkSanksiService.terbitkan] otomatis menandai pengaduan ini selesai
  // (lihat pengaduanId di dalamnya), jadi tidak perlu lagi menu terpisah
  // "Terbitkan SK Sanksi" di titik tiga.
  Future<void> _bukaTerbitkanSk(Pengaduan p) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TerbitkanSkScreen(
          user: widget.user,
          pengaduan: p,
          pengaduanId: p.supabaseId,
        ),
      ),
    );
    if (!mounted) return;
    await _refresh();
  }

  // ---------- (lama) Selesaikan tanpa SK — tidak lagi dipakai tombol utama,
  // tetap disimpan agar tidak menghapus fitur/logic yang sudah ada. ----------
  // ignore: unused_element
  Future<void> _bukaSelesaikan(Pengaduan p) async {
    final catatanController = TextEditingController();
    final nikController = TextEditingController(text: p.nikPelaku ?? '');
    final nominalController = TextEditingController();
    String catatanText = '';
    String nikText = '';
    String nominalText = '';

    final ok = await _openSheet<bool>((ctx, setSheetState) {
      return OnWidgetDispose(
        onDispose: () {
          catatanController.dispose();
          nikController.dispose();
          nominalController.dispose();
        },
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _grip(),
              const Text('Selesaikan Tindak Lanjut Administratif',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(p.nomorPengaduan,
                  style: TextStyle(
                      fontSize: 12.5, color: AppColors.textSecondary(context))),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDECEC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFF3C2C2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.trending_down_rounded,
                            size: 18, color: Color(0xFFC0392B)),
                        SizedBox(width: 6),
                        Text('Penurunan Gaji (Sanksi)',
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFC0392B))),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Opsional. Nominal akan langsung dipotong dari slip gaji '
                      'periode terbaru pegawai (terintegrasi payroll).',
                      style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary(context)),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nikController,
                      keyboardType: TextInputType.number,
                      decoration: roleGlassInputDecoration(
                        ctx,
                        labelText: 'NIK pegawai',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nominalController,
                      keyboardType: TextInputType.number,
                      decoration: roleGlassInputDecoration(
                        ctx,
                        labelText: 'Nominal penurunan (Rp)',
                        prefixText: 'Rp ',
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: catatanController,
                maxLines: 3,
                decoration: roleGlassInputDecoration(
                  ctx,
                  labelText: 'Catatan SDM (opsional)',
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    catatanText = catatanController.text.trim();
                    nikText = nikController.text.trim();
                    nominalText = nominalController.text;
                    Navigator.pop(ctx, true);
                  },
                  icon: const Icon(Icons.check_circle_rounded, size: 18),
                  label: const Text('Tandai Selesai'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });

    if (ok != true) return;
    final id = p.supabaseId;
    if (id == null) return;

    final nik = nikText;
    final nominal =
        int.tryParse(nominalText.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

    // Kalau salah satu field penurunan gaji diisi, keduanya wajib benar.
    if ((nik.isNotEmpty && nominal <= 0) || (nik.isEmpty && nominal > 0)) {
      _showSnack(
          'Lengkapi NIK dan nominal penurunan gaji, atau kosongkan keduanya.',
          Colors.red);
      return;
    }
    if (!mounted) return;

    final setuju = await showKonfirmasiDialog(
      context: context,
      judul: 'Konfirmasi Penyelesaian Pengaduan',
      pesan:
          'Apakah Anda yakin ingin menyelesaikan tindak lanjut pengaduan No. ${p.nomorPengaduan} ini?',
      labelKonfirmasi: 'Ya, Selesaikan',
      warnaKonfirmasi: const Color(0xFF27AE60),
      iconHeader: Icons.check_circle_outline,
    );
    if (!setuju) return;

    try {
      await PengaduanService.sdmSelesaikan(
        pengaduanId: id,
        oleh: widget.user.name,
        catatan: catatanText.isEmpty ? null : catatanText,
        nikTerlapor: nik.isEmpty ? null : nik,
        nominalPenurunanGaji: nominal > 0 ? nominal : null,
      );

      if (!mounted) return;
      _showSnack(
        nominal > 0
            ? '${p.nomorPengaduan} selesai. Gaji NIK $nik diturunkan (Rp$nominal).'
            : '${p.nomorPengaduan} ditandai selesai.',
        const Color(0xFF27AE60),
      );
      await _refresh();
    } catch (e) {
      if (mounted) _showSnack('Gagal memproses: $e', Colors.red);
    }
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
                          'MENUNGGU TINDAK LANJUT SDM',
                          menungguAktif,
                          (p) => _bukaTerbitkanSk(p),
                          'Tidak ada pengaduan yang perlu ditindaklanjuti.',
                          'Terbitkan SK Sanksi',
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
                                    p.sdmMenungguTindakLanjut
                                        ? (item) => _bukaTerbitkanSk(item)
                                        : null,
                                    p.sdmMenungguTindakLanjut
                                        ? 'Terbitkan SK Sanksi'
                                        : 'Detail'))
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
        subtitle: 'Selesaikan tindak lanjut administratif pegawai',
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
