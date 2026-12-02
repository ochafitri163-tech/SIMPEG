import 'package:flutter/material.dart';
import '../../models/pengaduan_model.dart';
import '../../models/pengaduan_service.dart';
import '../../models/user_role.dart';
import '../../theme/app_colors.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';
import 'detail_pengaduan_screen.dart';

/// Layar Riwayat Pengaduan yang dipakai bersama oleh SEMUA role
/// (Kadiv, KSPI, TPDPK, SDM, Pegawai, dan Direktur). Menampilkan seluruh
/// pengaduan yang relevan dengan role tersebut dalam gaya frosted glassmorphism
/// lengkap dengan filter status (Semua / Diproses / Selesai / Diarsipkan) dan
/// akses menuju halaman detail.
class RiwayatPengaduanScreen extends StatefulWidget {
  final AppUser user;
  const RiwayatPengaduanScreen({super.key, required this.user});

  @override
  State<RiwayatPengaduanScreen> createState() => _RiwayatPengaduanScreenState();
}

/// Kategori filter yang ditampilkan sebagai chip di bagian atas.
enum _FilterRiwayat { semua, diproses, selesai, arsip }

extension _FilterRiwayatX on _FilterRiwayat {
  String get label {
    switch (this) {
      case _FilterRiwayat.semua:
        return 'Semua';
      case _FilterRiwayat.diproses:
        return 'Diproses';
      case _FilterRiwayat.selesai:
        return 'Selesai';
      case _FilterRiwayat.arsip:
        return 'Diarsipkan';
    }
  }

  bool cocok(Pengaduan p) {
    switch (this) {
      case _FilterRiwayat.semua:
        return true;
      case _FilterRiwayat.selesai:
        return p.status == PengaduanStatus.selesai;
      case _FilterRiwayat.arsip:
        return p.status == PengaduanStatus.arsip;
      case _FilterRiwayat.diproses:
        return p.status != PengaduanStatus.selesai &&
            p.status != PengaduanStatus.arsip;
    }
  }
}

class _RiwayatPengaduanScreenState extends State<RiwayatPengaduanScreen> {
  static const Color _navy = Color(0xFF0D2C6E);
  static const Color _accentLight = Color(0xFF0284C7);
  static const Color _accentDark = Color(0xFF38BDF8);

  late Future<List<Pengaduan>> _future;
  _FilterRiwayat _filter = _FilterRiwayat.semua;

  /// Sumber data disesuaikan per role:
  /// - Pegawai (pelapor) HANYA melihat pengaduan miliknya sendiri (bukan
  ///   seluruh pengaduan semua orang).
  /// - Kadiv dibatasi sesuai divisinya (administrasi/teknik), sama seperti
  ///   di dashboard Kadiv, supaya tidak bocor ke divisi lain.
  /// - Role lain (KSPI, TPDPK, Direktur, SDM) melihat semua pengaduan
  ///   sesuai kewenangannya seperti sebelumnya.
  Future<List<Pengaduan>> _muatData() {
    if (widget.user.role == UserRole.pegawai) {
      return PengaduanService.punyaSayaSebagaiObjek(nik: widget.user.nik);
    }
    return PengaduanService.untukRoleSebagaiObjek(
      widget.user.role,
      divisiKadiv: widget.user.divisiKadiv?.name,
    );
  }

  @override
  void initState() {
    super.initState();
    _future = _muatData();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _muatData();
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return FeatureScaffold(
      title: 'Riwayat Pengaduan',
      subtitle: 'Pantau seluruh riwayat & alur pengaduan',
      icon: Icons.history_rounded,
      child: FutureBuilder<List<Pengaduan>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: GlassSurface(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444)
                                .withValues(alpha: isDark ? 0.20 : 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.error_outline_rounded,
                            color: Color(0xFFEF4444),
                            size: 24,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Gagal memuat riwayat: ${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary(context),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _refresh,
                          icon: const Icon(Icons.refresh_rounded, size: 17),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          final semua = (snapshot.data ?? []).toList()
            ..sort((a, b) => b.tanggalPengaduan.compareTo(a.tanggalPengaduan));
          final terfilter = semua.where(_filter.cocok).toList();

          return Column(
            children: [
              _buildFilterBar(semua),
              Expanded(
                child: RefreshIndicator(
                  color: isDark ? _accentDark : _accentLight,
                  onRefresh: _refresh,
                  child: terfilter.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          children: [
                            Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 760),
                                child: const GlassSurface(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 32,
                                  ),
                                  child: EmptyState(
                                    icon: Icons.inbox_rounded,
                                    message: 'Belum ada riwayat pengaduan.',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: terfilter.length,
                          itemBuilder: (_, i) => Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: _buildCard(terfilter[i]),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterBar(List<Pengaduan> semua) {
    final isDark = AppColors.isDark(context);

    int hitung(_FilterRiwayat f) => semua.where(f.cocok).length;
    IconData iconFor(_FilterRiwayat f) {
      switch (f) {
        case _FilterRiwayat.semua:
          return Icons.grid_view_rounded;
        case _FilterRiwayat.diproses:
          return Icons.autorenew_rounded;
        case _FilterRiwayat.selesai:
          return Icons.task_alt_rounded;
        case _FilterRiwayat.arsip:
          return Icons.archive_rounded;
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Row(
            children: [
              for (int i = 0; i < _FilterRiwayat.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _buildFilterButton(
                    filter: _FilterRiwayat.values[i],
                    icon: iconFor(_FilterRiwayat.values[i]),
                    count: hitung(_FilterRiwayat.values[i]),
                    isSelected: _filter == _FilterRiwayat.values[i],
                    isDark: isDark,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterButton({
    required _FilterRiwayat filter,
    required IconData icon,
    required int count,
    required bool isSelected,
    required bool isDark,
  }) {
    final Widget content = Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: _buildChipContent(
          icon: icon,
          label: filter.label,
          count: count,
          isSelected: isSelected,
          isDark: isDark,
        ),
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _filter = filter),
        borderRadius: BorderRadius.circular(14),
        child: isSelected
            ? AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.24),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _navy.withValues(alpha: 0.24),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: content,
              )
            : GlassSurface(
                borderRadius: 14,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.20)
                        : _navy.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
                child: content,
              ),
      ),
    );
  }

  Widget _buildChipContent({
    required IconData icon,
    required String label,
    required int count,
    required bool isSelected,
    required bool isDark,
  }) {
    final Color countBg = isSelected
        ? Colors.white.withValues(alpha: 0.22)
        : (isDark ? _accentDark : _accentLight).withValues(alpha: 0.12);
    final Color countFg = isSelected
        ? Colors.white
        : (isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1));

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: isSelected
              ? Colors.white
              : AppColors.textSecondary(context),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textPrimary(context),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: countBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: countFg,
            ),
          ),
        ),
      ],
    );
  }

  bool _tampilkanInfoPelapor(Pengaduan p) {
    if (p.anonim) return false;

    final userNik = widget.user.nik.trim();
    final userName = widget.user.name.trim().toLowerCase();

    // Pihak yang dilaporkan (terlapor) tidak boleh melihat identitas pelapor
    final nikPelaku = (p.nikPelaku ?? '').trim();
    final namaPelaku = (p.pihakTerlapor ?? '').trim().toLowerCase();
    final isTerlapor = (nikPelaku.isNotEmpty && userNik == nikPelaku) ||
        (namaPelaku.isNotEmpty && userName == namaPelaku);
    if (isTerlapor) return false;

    // Hanya KSPI dan Kadiv Kategori (Administrasi & Teknik) yang bisa melihat pelapor
    final isKspi = widget.user.role == UserRole.kspi ||
        widget.user.nik == '1711161' ||
        widget.user.name.toLowerCase().contains('dodi');
    final isKadivKategori = widget.user.role == UserRole.kadivKategori;

    return isKspi || isKadivKategori;
  }

  Widget _buildCard(Pengaduan p) {
    final isDark = AppColors.isDark(context);
    final Color accentFg = isDark ? _accentDark : _accentLight;
    final Color subColor = AppColors.textSecondary(context);

    return GlassSurface(
      margin: const EdgeInsets.only(bottom: 12),
      borderRadius: 18,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          splashColor: accentFg.withValues(alpha: 0.08),
          highlightColor: accentFg.withValues(alpha: 0.04),
          onTap: () {
            final id = p.supabaseId;
            if (id == null) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    PengaduanDetailScreen(user: widget.user, pengaduanId: id),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlassTrailingRow(
                  gap: 10,
                  leading: Text(
                    p.nomorPengaduan,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: accentFg,
                    ),
                  ),
                  trailing: StatusBadge(
                    label: p.status.label,
                    color: p.status.color,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  p.judul,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                if (_tampilkanInfoPelapor(p)) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Pelapor: ${p.namaPegawai}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: subColor,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.label_outline_rounded,
                        size: 13.5,
                        color: accentFg,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'Kategori: ${p.kategori} · ${formatTanggalJam(p.tanggalPengaduan)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: subColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Divider(height: 1, color: AppColors.divider(context)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.visibility_outlined,
                      size: 15,
                      color: subColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Ketuk untuk lihat detail & alur status',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: subColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: subColor.withValues(alpha: 0.75),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
