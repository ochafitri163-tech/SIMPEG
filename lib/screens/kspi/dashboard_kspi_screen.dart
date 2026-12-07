import 'package:flutter/material.dart';
import '../../login_screen.dart';
import '../../models/pengaduan_model.dart';
import '../../models/pengaduan_service.dart';
import '../../models/task_model.dart';
import '../../models/user_role.dart';
import '../../widgets/role_guard.dart';
import '../../widgets/pegawai_picker_sheet.dart';
import '../../widgets/konfirmasi_dialog.dart';
import '../../widgets/glass_ui.dart';
import '../../widgets/media_lampiran_picker.dart';
import '../../widgets/pengumuman_card.dart';
import '../../widgets/role_task_glass.dart';

import '../../theme/app_colors.dart';
import '../../services/api_service.dart';

enum _KspiClusterFilter {
  semua,
  diterimaKadiv,
  ditolakKadiv,
  pilihEksekutor,
  tinjauHasil,
  tindakLanjut,
  peninjauanKembali,
  selesai,
}

enum _TpdpkClusterFilter {
  semua,
  menungguPetugas,
  investigasi,
  revisi,
  tindakLanjut,
  selesai,
}

/// Dashboard untuk role KSPI & TPDPK (Dodi Sudrajat) — Tahap 3 & Tahap 4 (fungsional).
/// Mendukung pergantian tugas KSPI dan TPDPK secara in-place tanpa navigasi/perubahan ukuran halaman.
class DashboardKspiScreen extends StatefulWidget {
  final AppUser user;
  final bool showBackButton;
  final int initialTab;
  const DashboardKspiScreen({
    super.key,
    required this.user,
    this.showBackButton = true,
    this.initialTab = 0,
  });

  @override
  State<DashboardKspiScreen> createState() => _DashboardKspiScreenState();
}

class _DashboardKspiScreenState extends State<DashboardKspiScreen> {
  static const Color _navy = Color(0xFF0D2C6E);
  static const Color _accent = Color(0xFF2E86AB);

  /// 0: Tugas KSPI, 1: Tugas TPDPK
  late int _activeRoleTab;

  late Future<List<Pengaduan>> _futureKspi;
  late Future<List<Pengaduan>> _futureTpdpk;
  late Future<List<List<Pengaduan>>> _combinedFuture;

  /// Cluster filter tab status pengaduan
  _KspiClusterFilter _clusterFilter = _KspiClusterFilter.semua;
  _TpdpkClusterFilter _tpdpkClusterFilter = _TpdpkClusterFilter.semua;

  void _loadFutures() {
    _futureKspi = PengaduanService.untukRoleSebagaiObjek(UserRole.kspi);
    _futureTpdpk = PengaduanService.untukRoleSebagaiObjek(UserRole.tpdpk);
    _combinedFuture = Future.wait([_futureKspi, _futureTpdpk]);
  }

  @override
  void initState() {
    super.initState();
    _activeRoleTab = widget.initialTab;
    _loadFutures();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        periksaDanTampilkanPopupPengumuman(context, widget.user.role);
      }
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _loadFutures();
    });
    await _combinedFuture;
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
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

  // ---------- Jalankan & selesaikan tindak lanjut (status tindakLanjutBerjalan) ----------
  Future<void> _bukaSelesaikanTindakLanjut(Pengaduan p) async {
    final catatanController = TextEditingController();
    String catatanText = '';

    final ok = await _openSheet<bool>((ctx, setSheetState) {
      return OnWidgetDispose(
        onDispose: catatanController.dispose,
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _grip(),
            _judulSheet('Jalankan & Selesaikan Tindak Lanjut', p),
            _infoBlok('Instruksi Direktur', p.tindakLanjutDiminta ?? '-'),
            const SizedBox(height: 14),
            TextField(
              controller: catatanController,
              maxLines: 3,
              decoration: roleGlassInputDecoration(
                ctx,
                labelText: 'Keterangan penyelesaian (opsional)',
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  catatanText = catatanController.text.trim();
                  Navigator.pop(ctx, true);
                },
                icon: const Icon(Icons.task_alt_rounded, size: 18),
                label: const Text('Tandai Selesai & Teruskan ke SDM'),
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
    if (!mounted) return;

    final setuju = await showKonfirmasiDialog(
      context: context,
      judul: 'Konfirmasi Penyelesaian Tindak Lanjut',
      pesan:
          'Apakah Anda yakin tindak lanjut pengaduan No. ${p.nomorPengaduan} ini telah selesai dan siap diteruskan ke SDM?',
      labelKonfirmasi: 'Ya, Selesaikan',
      warnaKonfirmasi: const Color(0xFF27AE60),
      iconHeader: Icons.task_alt_rounded,
    );
    if (!setuju) return;

    try {
      await PengaduanService.selesaikanTindakLanjut(
        pengaduanId: id,
        oleh: widget.user.name,
        role: UserRole.kspi,
        catatan: catatanText.isEmpty ? null : catatanText,
      );

      final detail = await PengaduanService.detail(id);
      final pelaporId = detail?['pelapor_id'] as String?;
      if (pelaporId != null) {
        await NotificationService.kirimKePegawai(
          pegawaiId: pelaporId,
          judul: 'Pengaduan selesai',
          pesan:
              '${p.nomorPengaduan} — tindak lanjut telah dijalankan & dinyatakan selesai.',
          pengaduanId: id,
        );
      }

      if (!mounted) return;
      _showSnack('${p.nomorPengaduan} selesai & diteruskan ke SDM.',
          const Color(0xFF27AE60));
      await _refresh();
    } catch (e) {
      if (mounted) _showSnack('Gagal memproses: $e', Colors.red);
    }
  }

  // ---------- Teruskan ke Dirut / Tolak (status reviewKspi) ----------
  // Baik pengaduan yang tadinya DITERIMA maupun DITOLAK Kadiv sama-sama
  // masuk ke sini untuk ditinjau & diverifikasi ulang oleh KSPI. Dari
  // sini KSPI bisa meneruskan ke Direktur ATAU menolaknya sendiri
  // (wajib isi alasan) — bila ditolak, proses berhenti & diarsipkan.
  Future<void> _bukaTeruskanKeDirut(Pengaduan p) async {
    final catatanController = TextEditingController();
    String catatanText = '';
    String? errorCatatan;

    final aksi = await _openSheet<String>((ctx, setSheetState) {
      return OnWidgetDispose(
        onDispose: catatanController.dispose,
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _grip(),
            _judulSheet('Review & Verifikasi KSPI', p),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (p.keputusanKadiv == Keputusan.tolak
                        ? const Color(0xFFE74C3C)
                        : const Color(0xFF27AE60))
                    .withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    p.keputusanKadiv == Keputusan.tolak
                        ? Icons.close_rounded
                        : Icons.check_rounded,
                    size: 16,
                    color: p.keputusanKadiv == Keputusan.tolak
                        ? const Color(0xFFE74C3C)
                        : const Color(0xFF27AE60),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Keputusan Kadiv: ${p.keputusanKadiv?.label ?? '-'}'
                      '${(p.catatanKadiv ?? '').trim().isNotEmpty ? ' — ${p.catatanKadiv}' : ''}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _infoBlok('Judul', p.judul),
            const SizedBox(height: 10),
            _infoBlok('Deskripsi', p.deskripsi),
            const SizedBox(height: 16),
            TextField(
              controller: catatanController,
              maxLines: 3,
              onChanged: (_) {
                if (errorCatatan != null) {
                  setSheetState(() => errorCatatan = null);
                }
              },
              decoration: roleGlassInputDecoration(
                ctx,
                labelText:
                    'Catatan (opsional utk teruskan, WAJIB bila tolak)',
                errorText: errorCatatan,
              ),
            ),
            if (errorCatatan != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE74C3C).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE74C3C).withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFE74C3C), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorCatatan!,
                        style: const TextStyle(
                          color: Color(0xFFE74C3C),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      if (catatanController.text.trim().isEmpty) {
                        setSheetState(() {
                          errorCatatan = 'Alasan penolakan wajib diisi.';
                        });
                        return;
                      }
                      catatanText = catatanController.text.trim();
                      Navigator.pop(ctx, 'tolak');
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Tolak'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFE74C3C),
                      side: const BorderSide(color: Color(0xFFE74C3C)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      catatanText = catatanController.text.trim();
                      Navigator.pop(ctx, 'teruskan');
                    },
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text('Teruskan'),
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
          ],
        ),
      ),
      );
    });

    if (aksi == null) return;
    final id = p.supabaseId;
    if (id == null) return;
    if (!mounted) return;

    final bool isTolak = aksi == 'tolak';
    final setuju = await showKonfirmasiDialog(
      context: context,
      judul: isTolak ? 'Konfirmasi Penolakan KSPI' : 'Konfirmasi Teruskan ke Dirut',
      pesan: isTolak
          ? 'Apakah Anda yakin ingin MENOLAK pengaduan No. ${p.nomorPengaduan} ini dan mengarsipkannya?'
          : 'Apakah Anda yakin ingin MENERUSKAN pengaduan No. ${p.nomorPengaduan} ini ke Direktur Utama?',
      labelKonfirmasi: isTolak ? 'Ya, Tolak' : 'Ya, Teruskan',
      warnaKonfirmasi: isTolak ? const Color(0xFFE74C3C) : const Color(0xFF27AE60),
      iconHeader: isTolak ? Icons.cancel_outlined : Icons.send_rounded,
    );
    if (!setuju) return;

    try {
      if (aksi == 'tolak') {
        await PengaduanService.kspiTolak(
          pengaduanId: id,
          oleh: widget.user.name,
          catatan: catatanController.text.trim(),
        );
        if (!mounted) return;
        _showSnack(
            '${p.nomorPengaduan} ditolak KSPI & diarsipkan. Pelapor telah diberi tahu.',
            const Color(0xFFE74C3C));
      } else {
        await PengaduanService.kspiTeruskanKeDirut(
          pengaduanId: id,
          oleh: widget.user.name,
          catatan: catatanText.isEmpty ? null : catatanText,
        );
        if (!mounted) return;
        _showSnack('${p.nomorPengaduan} diteruskan ke Direktur.',
            const Color(0xFF27AE60));
      }
      await _refresh();
    } catch (e) {
      if (mounted) _showSnack('Gagal memproses: $e', Colors.red);
    }
  }

  Future<T?> _openSheet<T>(
      Widget Function(BuildContext, void Function(void Function())) builder) {
    return showGlassStatefulSheet<T>(
      context: context,
      builder: builder,
    );
  }

  Widget _grip() => const GlassSheetDragHandle();

  Widget _judulSheet(String title, Pengaduan p) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(p.nomorPengaduan,
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary(context))),
          const SizedBox(height: 16),
        ],
      );

  // ---------- 1. Review awal & pilih eksekutor ----------
  Future<void> _bukaReviewAwal(Pengaduan p) async {
    List<PegawaiOption> selectedExecutors = [];
    final catatanController = TextEditingController();
    String catatanText = '';
    String? errorExecutors;

    final ok = await _openSheet<bool>((ctx, setSheetState) {
      return OnWidgetDispose(
        onDispose: catatanController.dispose,
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _grip(),
            _judulSheet('Review & Pilih Eksekutor', p),
            if ((p.catatanPeninjauanKembali ?? '').isNotEmpty) ...[
              _infoBlok(
                  'Peninjauan Kembali dari Direktur', p.catatanPeninjauanKembali!),
              const SizedBox(height: 14),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Eksekutor Pegawai',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                if (selectedExecutors.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: _accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${selectedExecutors.length} Terpilih',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: _accent),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Pilih tim eksekutor investigasi (Kadiv SPI / TPDPK).',
              style: TextStyle(fontSize: 11.5, color: Colors.grey),
            ),
            const SizedBox(height: 10),

            // Selector Button / List Card untuk Eksekutor
            if (selectedExecutors.isEmpty)
              InkWell(
                onTap: () async {
                  final res = await showPegawaiMultiPickerSheet(
                    context: ctx,
                    selectedPegawaiList: selectedExecutors,
                    title: 'Pilih Tim Eksekutor Investigasi',
                  );
                  if (res != null) {
                    setSheetState(() => selectedExecutors = res);
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF1E2638)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF2C384E)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.person_add_alt_1_rounded,
                          color: _accent, size: 22),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Pilih Tim Eksekutor',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _accent,
                          ),
                        ),
                      ),
                      Icon(Icons.arrow_drop_down_rounded, color: _accent),
                    ],
                  ),
                ),
              )
            else
              Column(
                children: [
                  ...selectedExecutors.map((peg) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: _accent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _accent.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: _accent,
                            child: Text(
                              peg.initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  peg.name,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${peg.jabatan} • NIK: ${peg.nik}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded,
                                size: 18, color: Colors.redAccent),
                            onPressed: () {
                              setSheetState(() {
                                selectedExecutors
                                    .removeWhere((item) => item.id == peg.id);
                              });
                            },
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 4),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final res = await showPegawaiMultiPickerSheet(
                        context: ctx,
                        selectedPegawaiList: selectedExecutors,
                        title: 'Edit Tim Eksekutor Investigasi',
                      );
                      if (res != null) {
                        setSheetState(() => selectedExecutors = res);
                      }
                    },
                    icon: const Icon(Icons.group_add_rounded, size: 18),
                    label: const Text('Tambah / Edit Tim Eksekutor'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _accent,
                      side: const BorderSide(color: _accent),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 16),

            TextField(
              controller: catatanController,
              maxLines: 3,
              decoration: roleGlassInputDecoration(
                ctx,
                labelText: 'Catatan Penugasan (opsional)',
                hintText: 'Tambahkan instruksi khusus untuk para eksekutor...',
              ),
            ),
            if (errorExecutors != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE74C3C).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE74C3C).withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFE74C3C), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorExecutors!,
                        style: const TextStyle(
                          color: Color(0xFFE74C3C),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (selectedExecutors.isEmpty) {
                    setSheetState(() {
                      errorExecutors = 'Harap pilih minimal 1 pegawai eksekutor.';
                    });
                    return;
                  }
                  catatanText = catatanController.text.trim();
                  Navigator.pop(ctx, true);
                },
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(selectedExecutors.isEmpty
                    ? 'Tetapkan Eksekutor & Buat Tugas'
                    : 'Tetapkan ${selectedExecutors.length} Eksekutor & Buat Tugas'),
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

    if (ok != true || selectedExecutors.isEmpty) return;
    final id = p.supabaseId;
    if (id == null) return;
    if (!mounted) return;

    final names = selectedExecutors.map((e) => e.name).join(', ');
    final setuju = await showKonfirmasiDialog(
      context: context,
      judul: 'Konfirmasi Penugasan Eksekutor',
      pesan:
          'Apakah Anda yakin ingin menugaskan $names sebagai eksekutor investigasi pengaduan No. ${p.nomorPengaduan}?',
      labelKonfirmasi: 'Ya, Tugaskan',
      warnaKonfirmasi: _navy,
      iconHeader: Icons.person_add_alt_1_rounded,
    );
    if (!setuju) return;

    try {
      await PengaduanService.reviewDanPilihEksekutor(
        pengaduanId: id,
        oleh: widget.user.name,
        selectedExecutors: selectedExecutors,
        eksekutorCategory: selectedExecutors.first.role,
        divisiKadiv: selectedExecutors.first.divisiKadiv,
        catatan: catatanText.isEmpty ? null : catatanText,
      );

      if (!mounted) return;
      final names = selectedExecutors.map((e) => e.name).join(', ');
      _showSnack(
          '${p.nomorPengaduan} berhasil ditugaskan ke: $names.',
          const Color(0xFF27AE60));
      await _refresh();
    } catch (e) {
      if (mounted) _showSnack('Gagal memproses penugasan: $e', Colors.red);
    }
  }

  // ---------- 2. Review hasil investigasi dari TPDPK ----------
  Future<void> _bukaReviewHasil(Pengaduan p) async {
    bool sesuai = true;
    final catatanController = TextEditingController();
    String catatanText = '';
    String? errorCatatan;

    final ok = await _openSheet<bool>((ctx, setSheetState) {
      return OnWidgetDispose(
        onDispose: catatanController.dispose,
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _grip(),
            _judulSheet('Tinjau Hasil Investigasi', p),
            _infoBlok('Hasil Investigasi', p.hasilInvestigasi ?? '-'),
            const SizedBox(height: 10),
            _infoBlok('Surat Rekomendasi', p.suratRekomendasi ?? '-'),
            const SizedBox(height: 16),
            const Text('Apakah hasil investigasi sudah sesuai?',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Sesuai', style: TextStyle(fontSize: 12)),
                    selected: sesuai,
                    selectedColor: const Color(0xFF27AE60),
                    labelStyle: TextStyle(
                        color: sesuai ? Colors.white : AppColors.textPrimary(context),
                        fontWeight: FontWeight.w600),
                    onSelected: (_) => setSheetState(() {
                      sesuai = true;
                      errorCatatan = null;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Belum sesuai',
                        style: TextStyle(fontSize: 12)),
                    selected: !sesuai,
                    selectedColor: const Color(0xFFE74C3C),
                    labelStyle: TextStyle(
                        color: !sesuai ? Colors.white : AppColors.textPrimary(context),
                        fontWeight: FontWeight.w600),
                    onSelected: (_) => setSheetState(() => sesuai = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: catatanController,
              maxLines: 3,
              onChanged: (_) {
                if (errorCatatan != null) {
                  setSheetState(() => errorCatatan = null);
                }
              },
              decoration: roleGlassInputDecoration(
                ctx,
                labelText: sesuai
                    ? 'Catatan untuk Direktur (opsional)'
                    : 'Alasan revisi (wajib)',
                errorText: errorCatatan,
              ),
            ),
            if (errorCatatan != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE74C3C).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE74C3C).withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFE74C3C), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorCatatan!,
                        style: const TextStyle(
                          color: Color(0xFFE74C3C),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (!sesuai && catatanController.text.trim().isEmpty) {
                    setSheetState(() {
                      errorCatatan = 'Alasan revisi wajib diisi.';
                    });
                    return;
                  }
                  catatanText = catatanController.text.trim();
                  Navigator.pop(ctx, true);
                },
                icon: Icon(sesuai ? Icons.send_rounded : Icons.replay_rounded,
                    size: 18),
                label: Text(
                    sesuai ? 'Kirim ke Direktur' : 'Kembalikan untuk Revisi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: sesuai ? _navy : const Color(0xFFE74C3C),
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
    if (!mounted) return;

    final setuju = await showKonfirmasiDialog(
      context: context,
      judul: sesuai ? 'Konfirmasi Hasil Sesuai' : 'Konfirmasi Kembalikan Revisi',
      pesan: sesuai
          ? 'Apakah Anda yakin hasil investigasi pengaduan No. ${p.nomorPengaduan} sudah sesuai dan siap diteruskan ke Direktur Utama?'
          : 'Apakah Anda yakin ingin mengembalikan hasil investigasi pengaduan No. ${p.nomorPengaduan} ke eksekutor untuk direvisi?',
      labelKonfirmasi: sesuai ? 'Ya, Teruskan ke Dirut' : 'Ya, Kembalikan',
      warnaKonfirmasi: sesuai ? const Color(0xFF27AE60) : const Color(0xFFE74C3C),
      iconHeader: sesuai ? Icons.check_circle_outline : Icons.replay_rounded,
    );
    if (!setuju) return;

    try {
      await PengaduanService.reviewHasilInvestigasi(
        pengaduanId: id,
        oleh: widget.user.name,
        sesuai: sesuai,
        catatan: catatanText.isEmpty ? null : catatanText,
      );

      await NotificationService.kirimKeRole(
        role: sesuai ? UserRole.direktur : UserRole.tpdpk,
        judul:
            sesuai ? 'Menunggu persetujuan Anda' : 'Revisi investigasi diminta',
        pesan: sesuai
            ? '${p.nomorPengaduan} menunggu persetujuan Direktur.'
            : '${p.nomorPengaduan} dikembalikan untuk revisi investigasi.',
        pengaduanId: id,
      );

      if (!mounted) return;
      _showSnack(
        sesuai
            ? '${p.nomorPengaduan} dikirim ke Direktur.'
            : '${p.nomorPengaduan} dikembalikan untuk revisi.',
        sesuai ? const Color(0xFF27AE60) : const Color(0xFFE67E22),
      );
      await _refresh();
    } catch (e) {
      if (mounted) _showSnack('Gagal memproses: $e', Colors.red);
    }
  }

  // ---------- 3. Revisi setelah penolakan Direktur ----------
  // ignore: unused_element
  Future<void> _bukaRevisiPenolakan(Pengaduan p) async {
    final catatanController = TextEditingController();
    String catatanText = '';
    String? errorCatatan;

    final ok = await _openSheet<bool>((ctx, setSheetState) {
      return OnWidgetDispose(
        onDispose: catatanController.dispose,
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _grip(),
            _judulSheet('Revisi Setelah Penolakan Direktur', p),
            _infoBlok(
                'Alasan Penolakan Direktur', p.alasanPenolakanDirektur ?? '-'),
            const SizedBox(height: 14),
            TextField(
              controller: catatanController,
              maxLines: 3,
              onChanged: (_) {
                if (errorCatatan != null) {
                  setSheetState(() => errorCatatan = null);
                }
              },
              decoration: roleGlassInputDecoration(
                ctx,
                labelText: 'Catatan revisi',
                errorText: errorCatatan,
              ),
            ),
            if (errorCatatan != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE74C3C).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE74C3C).withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFE74C3C), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorCatatan!,
                        style: const TextStyle(
                          color: Color(0xFFE74C3C),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (catatanController.text.trim().isEmpty) {
                    setSheetState(() {
                      errorCatatan = 'Catatan revisi wajib diisi.';
                    });
                    return;
                  }
                  catatanText = catatanController.text.trim();
                  Navigator.pop(ctx, true);
                },
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('Kirim Ulang ke Direktur'),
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
    if (!mounted) return;

    final setuju = await showKonfirmasiDialog(
      context: context,
      judul: 'Konfirmasi Kirim Ulang ke Direktur',
      pesan:
          'Apakah Anda yakin ingin mengirim ulang pengaduan No. ${p.nomorPengaduan} yang telah direvisi ini ke Direktur Utama?',
      labelKonfirmasi: 'Ya, Kirim Ulang',
      warnaKonfirmasi: const Color(0xFF27AE60),
      iconHeader: Icons.send_rounded,
    );
    if (!setuju) return;

    try {
      await PengaduanService.kirimUlangSetelahRevisiKspi(
        pengaduanId: id,
        oleh: widget.user.name,
        catatanRevisi: catatanText,
      );

      await NotificationService.kirimKeRole(
        role: UserRole.direktur,
        judul: 'Revisi dari KSPI',
        pesan: '${p.nomorPengaduan} dikirim ulang setelah direvisi KSPI.',
        pengaduanId: id,
      );

      if (!mounted) return;
      _showSnack('${p.nomorPengaduan} dikirim ulang ke Direktur.',
          const Color(0xFF27AE60));
      await _refresh();
    } catch (e) {
      if (mounted) _showSnack('Gagal memproses: $e', Colors.red);
    }
  }

  // ---------- 4. Peninjauan kembali dari Direktur ----------
  Future<void> _bukaPeninjauanKembali(Pengaduan p) async {
    final catatanController = TextEditingController();
    String catatanText = '';
    final ok = await _openSheet<bool>((ctx, setSheetState) {
      return OnWidgetDispose(
        onDispose: catatanController.dispose,
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _grip(),
            _judulSheet('Peninjauan Kembali dari Direktur', p),
            _infoBlok('Catatan Direktur', p.catatanPeninjauanKembali ?? '-'),
            const SizedBox(height: 14),
            TextField(
              controller: catatanController,
              maxLines: 3,
              decoration: roleGlassInputDecoration(
                ctx,
                labelText: 'Catatan pengiriman ulang (opsional)',
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  catatanText = catatanController.text.trim();
                  Navigator.pop(ctx, true);
                },
                icon: const Icon(Icons.search_rounded, size: 18),
                label: const Text('Kirim untuk Investigasi Ulang'),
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
    if (!mounted) return;

    final setuju = await showKonfirmasiDialog(
      context: context,
      judul: 'Konfirmasi Investigasi Ulang',
      pesan:
          'Apakah Anda yakin ingin mengirim pengaduan No. ${p.nomorPengaduan} ini untuk dilakukan investigasi ulang?',
      labelKonfirmasi: 'Ya, Kirim Ulang',
      warnaKonfirmasi: const Color(0xFF8E44AD),
      iconHeader: Icons.search_rounded,
    );
    if (!setuju) return;

    try {
      await PengaduanService.kirimUntukInvestigasiUlang(
        pengaduanId: id,
        oleh: widget.user.name,
        catatan: catatanText.isEmpty ? null : catatanText,
      );

      await NotificationService.kirimKeRole(
        role: UserRole.tpdpk,
        judul: 'Investigasi ulang diminta',
        pesan:
            '${p.nomorPengaduan} perlu investigasi ulang (peninjauan kembali Direktur).',
        pengaduanId: id,
      );

      if (!mounted) return;
      _showSnack('${p.nomorPengaduan} dikirim untuk investigasi ulang.',
          const Color(0xFF27AE60));
      await _refresh();
    } catch (e) {
      if (mounted) _showSnack('Gagal memproses: $e', Colors.red);
    }
  }

  Widget _infoBlok(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: roleGlassSubDecoration(context, radius: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary(context))),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 12.5)),
        ],
      ),
    );
  }

  // ==================== AKSI TPDPK ====================
  // ---------- 1. TPDPK: Pilih petugas investigasi ----------
  Future<void> _bukaPilihPetugasTpdpk(Pengaduan p) async {
    final petugasController = TextEditingController();
    String petugasText = '';
    String? errorPetugas;
    final ok = await _openSheet<bool>((ctx, setSheetState) {
      return OnWidgetDispose(
        onDispose: petugasController.dispose,
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _grip(),
            _judulSheet('Tetapkan Petugas Investigasi', p),
            TextField(
              controller: petugasController,
              onChanged: (_) {
                if (errorPetugas != null) {
                  setSheetState(() => errorPetugas = null);
                }
              },
              decoration: roleGlassInputDecoration(
                ctx,
                labelText: 'Nama petugas investigasi',
                errorText: errorPetugas,
              ),
            ),
            if (errorPetugas != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE74C3C).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE74C3C).withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFE74C3C), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorPetugas!,
                        style: const TextStyle(
                          color: Color(0xFFE74C3C),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (petugasController.text.trim().isEmpty) {
                    setSheetState(() {
                      errorPetugas = 'Nama petugas wajib diisi.';
                    });
                    return;
                  }
                  petugasText = petugasController.text.trim();
                  Navigator.pop(ctx, true);
                },
                icon: const Icon(Icons.badge_rounded, size: 18),
                label: const Text('Tetapkan & Mulai Investigasi'),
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
    if (!mounted) return;

    final setuju = await showKonfirmasiDialog(
      context: context,
      judul: 'Konfirmasi Penetapan Petugas',
      pesan:
          'Apakah Anda yakin ingin menetapkan $petugasText sebagai petugas investigasi pengaduan No. ${p.nomorPengaduan}?',
      labelKonfirmasi: 'Ya, Tetapkan',
      warnaKonfirmasi: _navy,
      iconHeader: Icons.badge_rounded,
    );
    if (!setuju) return;

    try {
      await PengaduanService.tpdpkPilihPetugas(
        pengaduanId: id,
        oleh: widget.user.name,
        petugas: petugasText,
      );

      if (!mounted) return;
      _showSnack('Petugas investigasi ditetapkan untuk ${p.nomorPengaduan}.',
          const Color(0xFF27AE60));
      await _refresh();
    } catch (e) {
      if (mounted) _showSnack('Gagal memproses: $e', Colors.red);
    }
  }

  // ---------- 2. TPDPK: Kirim hasil investigasi + surat rekomendasi ----------
  Future<void> _bukaKirimHasilTpdpk(Pengaduan p, {required bool revisi}) async {
    final hasilController =
        TextEditingController(text: revisi ? (p.hasilInvestigasi ?? '') : '');
    final rekomendasiController =
        TextEditingController(text: revisi ? (p.suratRekomendasi ?? '') : '');
    String hasilText = '';
    String rekomendasiText = '';
    String kesimpulanInvestigasi = p.kesimpulanInvestigasi ?? 'terbukti';
    String? errorHasil;
    final mediaController = MediaLampiranController();
    if (revisi) {
      mediaController.foto.addAll(p.investigasiFoto);
      mediaController.video.addAll(p.investigasiVideo);
      mediaController.voice.addAll(p.investigasiVoice);
      mediaController.dokumen.addAll(p.investigasiDokumen);
    }

    final ok = await _openSheet<bool>((ctx, setSheetState) {
      return OnWidgetDispose(
        onDispose: () {
          hasilController.dispose();
          rekomendasiController.dispose();
        },
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _grip(),
            _judulSheet(
                revisi
                    ? 'Kirim Ulang Hasil Investigasi (Revisi)'
                    : 'Hasil Investigasi & Surat Rekomendasi',
                p),
            if (revisi && (p.catatanReviewHasilKspi ?? '').isNotEmpty) ...[
              _infoBlok('Catatan Revisi dari KSPI', p.catatanReviewHasilKspi!),
              const SizedBox(height: 14),
            ],
            Text(
              'Kesimpulan Pemeriksaan *',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setSheetState(() => kesimpulanInvestigasi = 'terbukti'),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      decoration: BoxDecoration(
                        color: kesimpulanInvestigasi == 'terbukti'
                            ? const Color(0xFFE74C3C).withValues(alpha: 0.1)
                            : AppColors.surfaceMuted(context),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: kesimpulanInvestigasi == 'terbukti'
                              ? const Color(0xFFE74C3C)
                              : AppColors.divider(context),
                          width: kesimpulanInvestigasi == 'terbukti' ? 1.5 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text('Terbukti',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: kesimpulanInvestigasi == 'terbukti'
                                  ? const Color(0xFFE74C3C)
                                  : AppColors.textPrimary(context),
                            )),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => setSheetState(() => kesimpulanInvestigasi = 'tidak_terbukti'),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      decoration: BoxDecoration(
                        color: kesimpulanInvestigasi == 'tidak_terbukti'
                            ? const Color(0xFF27AE60).withValues(alpha: 0.1)
                            : AppColors.surfaceMuted(context),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: kesimpulanInvestigasi == 'tidak_terbukti'
                              ? const Color(0xFF27AE60)
                              : AppColors.divider(context),
                          width: kesimpulanInvestigasi == 'tidak_terbukti' ? 1.5 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text('Tidak Terbukti',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: kesimpulanInvestigasi == 'tidak_terbukti'
                                  ? const Color(0xFF27AE60)
                                  : AppColors.textPrimary(context),
                            )),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: hasilController,
              maxLines: 4,
              onChanged: (_) {
                if (errorHasil != null) {
                  setSheetState(() => errorHasil = null);
                }
              },
              decoration: roleGlassInputDecoration(
                ctx,
                labelText: 'Hasil Pemeriksaan / Berita Acara *',
                hintText: 'Tuliskan kronologi dan ringkasan pemeriksaan...',
                errorText: errorHasil,
              ),
            ),
            if (errorHasil != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE74C3C).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE74C3C).withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFE74C3C), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorHasil!,
                        style: const TextStyle(
                          color: Color(0xFFE74C3C),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: rekomendasiController,
              maxLines: 3,
              decoration: roleGlassInputDecoration(
                ctx,
                labelText: 'Rekomendasi Tindak Lanjut (opsional)',
                hintText: 'Contoh: Rekomendasi sanksi, pembinaan, dll...',
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Bukti Investigasi (Foto / Dokumen) *',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                if (mediaController.foto.isNotEmpty ||
                    mediaController.dokumen.isNotEmpty)
                  Text(
                    '${mediaController.foto.length} Foto, ${mediaController.dokumen.length} Dokumen',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF27AE60),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (mediaController.foto.isEmpty &&
                mediaController.dokumen.isEmpty &&
                mediaController.isEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFE74C3C).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: const Color(0xFFE74C3C).withValues(alpha: 0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: Color(0xFFE74C3C), size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pemberitahuan: Foto bukti investigasi belum diinput. Harap lampirkan bukti foto temuan atau dokumen pendukung.',
                        style: TextStyle(
                          color: Color(0xFFE74C3C),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            MediaLampiranPicker(
              controller: mediaController,
              prefix: p.nomorPengaduan,
              bucket: 'pengaduan-bukti',
              onChanged: () => setSheetState(() {
                if (errorHasil != null) errorHasil = null;
              }),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (hasilController.text.trim().isEmpty) {
                    setSheetState(() {
                      errorHasil = 'Hasil pemeriksaan wajib diisi.';
                    });
                    return;
                  }
                  if (mediaController.foto.isEmpty &&
                      mediaController.dokumen.isEmpty &&
                      mediaController.isEmpty) {
                    setSheetState(() {
                      errorHasil =
                          'Foto bukti investigasi belum diinput! Harap lampirkan bukti foto atau dokumen pendukung.';
                    });
                    return;
                  }
                  hasilText = hasilController.text.trim();
                  rekomendasiText = rekomendasiController.text.trim();
                  Navigator.pop(ctx, true);
                },
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(revisi
                    ? 'Kirim Ulang Hasil Investigasi'
                    : 'Kirim Hasil Investigasi'),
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
    if (!mounted) return;

    final setuju = await showKonfirmasiDialog(
      context: context,
      judul: 'Konfirmasi Kirim Hasil Investigasi',
      pesan:
          'Apakah Anda yakin hasil investigasi pengaduan No. ${p.nomorPengaduan} sudah lengkap dan siap dikirim?',
      labelKonfirmasi: 'Ya, Kirim Hasil',
      warnaKonfirmasi: _navy,
      iconHeader: Icons.send_rounded,
    );
    if (!setuju) return;

    try {
      if (revisi) {
        await PengaduanService.kirimRevisiInvestigasi(
          pengaduanId: id,
          oleh: widget.user.name,
          hasil: hasilText,
          rekomendasi: rekomendasiText,
          foto: mediaController.foto,
          video: mediaController.video,
          voice: mediaController.voice,
          dokumen: mediaController.dokumen,
        );
        await NotificationService.kirimKeRole(
          role: UserRole.kspi,
          judul: 'Hasil investigasi masuk',
          pesan:
              '${p.nomorPengaduan} dikirim ulang (revisi), menunggu review KSPI.',
          pengaduanId: id,
        );
      } else {
        await PengaduanService.kirimHasilInvestigasi(
          pengaduanId: id,
          oleh: widget.user.name,
          role: UserRole.tpdpk,
          hasil: hasilText,
          rekomendasi: rekomendasiText,
          kesimpulanInvestigasi: kesimpulanInvestigasi,
          foto: mediaController.foto,
          video: mediaController.video,
          voice: mediaController.voice,
          dokumen: mediaController.dokumen,
        );
      }

      if (!mounted) return;
      _showSnack(
          revisi
              ? 'Hasil revisi ${p.nomorPengaduan} dikirim ke KSPI.'
              : 'Hasil investigasi ${p.nomorPengaduan} diteruskan ke Dirut.',
          const Color(0xFF27AE60));
      await _refresh();
    } catch (e) {
      if (mounted) _showSnack('Gagal memproses: $e', Colors.red);
    }
  }

  Future<void> _bukaRevisiTpdpk(Pengaduan p) => _bukaKirimHasilTpdpk(p, revisi: true);

  // ---------- 3. TPDPK: Selesaikan tindak lanjut ----------
  Future<void> _bukaSelesaikanTindakLanjutTpdpk(Pengaduan p) async {
    final catatanController = TextEditingController();
    String catatanText = '';

    final konfirmasi = await showGlassStatefulSheet<bool>(
      context: context,
      builder: (ctx, _) {
        return OnWidgetDispose(
          onDispose: catatanController.dispose,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _grip(),
                  const Text('Selesaikan Tindak Lanjut',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(p.nomorPengaduan,
                      style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary(context))),
                  const SizedBox(height: 14),
                  _infoBlok('Instruksi Direktur', p.tindakLanjutDiminta ?? '-'),
                  const SizedBox(height: 14),
                  TextField(
                    controller: catatanController,
                    maxLines: 3,
                    decoration: roleGlassInputDecoration(
                      ctx,
                      labelText: 'Keterangan penyelesaian (opsional)',
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        catatanText = catatanController.text.trim();
                        Navigator.pop(ctx, true);
                      },
                      icon: const Icon(Icons.task_alt_rounded, size: 18),
                      label: const Text('Tandai Selesai'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E8449),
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
      },
    );

    if (konfirmasi != true) return;
    final id = p.supabaseId;
    if (id == null) return;
    if (!mounted) return;

    final setuju = await showKonfirmasiDialog(
      context: context,
      judul: 'Konfirmasi Penyelesaian Tindak Lanjut',
      pesan:
          'Apakah Anda yakin tindak lanjut pengaduan No. ${p.nomorPengaduan} ini telah selesai dilaksanakan?',
      labelKonfirmasi: 'Ya, Selesaikan',
      warnaKonfirmasi: const Color(0xFF1E8449),
      iconHeader: Icons.task_alt_rounded,
    );
    if (!setuju) return;

    try {
      await PengaduanService.selesaikanTindakLanjut(
        pengaduanId: id,
        oleh: widget.user.name,
        role: UserRole.tpdpk,
        catatan: catatanText.isEmpty ? null : catatanText,
      );

      final detail = await PengaduanService.detail(id);
      final pelaporId = detail?['pelapor_id'] as String?;
      if (pelaporId != null) {
        await NotificationService.kirimKePegawai(
          pegawaiId: pelaporId,
          judul: 'Pengaduan selesai',
          pesan:
              '${p.nomorPengaduan} — tindak lanjut telah dijalankan & dinyatakan selesai.',
          pengaduanId: id,
        );
      }

      if (!mounted) return;
      _showSnack(
          '${p.nomorPengaduan} ditandai selesai.', const Color(0xFF27AE60));
      await _refresh();
    } catch (e) {
      if (mounted) _showSnack('Gagal memproses: $e', Colors.red);
    }
  }

  Widget _buildTpdpkClusterBar({
    required int countSemua,
    required int countMenungguPetugas,
    required int countInvestigasi,
    required int countRevisi,
    required int countTindakLanjut,
    required int countSelesai,
  }) {
    return RoleGlassClusterBar<_TpdpkClusterFilter>(
      selected: _tpdpkClusterFilter,
      onSelected: (filter) => setState(() => _tpdpkClusterFilter = filter),
      items: [
        RoleClusterChipItem(
          value: _TpdpkClusterFilter.semua,
          label: 'Semua',
          count: countSemua,
          icon: Icons.grid_view_rounded,
        ),
        RoleClusterChipItem(
          value: _TpdpkClusterFilter.menungguPetugas,
          label: 'Tugaskan Petugas',
          count: countMenungguPetugas,
          icon: Icons.person_add_alt_1_rounded,
        ),
        RoleClusterChipItem(
          value: _TpdpkClusterFilter.investigasi,
          label: 'Investigasi Berjalan',
          count: countInvestigasi,
          icon: Icons.search_rounded,
        ),
        RoleClusterChipItem(
          value: _TpdpkClusterFilter.revisi,
          label: 'Perlu Revisi',
          count: countRevisi,
          icon: Icons.edit_note_rounded,
        ),
        RoleClusterChipItem(
          value: _TpdpkClusterFilter.tindakLanjut,
          label: 'Tindak Lanjut',
          count: countTindakLanjut,
          icon: Icons.build_circle_rounded,
        ),
        RoleClusterChipItem(
          value: _TpdpkClusterFilter.selesai,
          label: 'Selesai & Arsip',
          count: countSelesai,
          icon: Icons.task_alt_rounded,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      user: widget.user,
      allowedRoles: const [UserRole.kspi, UserRole.tpdpk],
      child: Scaffold(
        backgroundColor: roleGlassScaffoldBackground(context),
        body: GlassAtmosphere(
          child: FutureBuilder<List<List<Pengaduan>>>(
            future: _combinedFuture,
            builder: (context, snapshot) {
              Widget content;

              if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                content = const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator(color: _accent)),
                );
              } else if (snapshot.hasError && !snapshot.hasData) {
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
              final lists = snapshot.data ?? [[], []];
              final semuaKspi = (lists.isNotEmpty ? List<Pengaduan>.from(lists[0]) : <Pengaduan>[])
                ..sort((a, b) => b.tanggalPengaduan.compareTo(a.tanggalPengaduan));
              final semuaTpdpk = (lists.length > 1 ? List<Pengaduan>.from(lists[1]) : <Pengaduan>[])
                ..sort((a, b) => b.tanggalPengaduan.compareTo(a.tanggalPengaduan));

              if (_activeRoleTab == 0) {
                final siapTeruskanDiterimaAktif = semuaKspi
                    .where((p) =>
                        p.kspiMenungguReviewAwal &&
                        p.keputusanKadiv != Keputusan.tolak)
                    .toList();
                final siapTeruskanDiterimaCluster = urutkanClusterPengaduan(
                  semuaKspi.where((p) => p.kspiMasukClusterDiterimaKadiv),
                  (p) => p.kspiMenungguReviewAwal,
                );
                final siapTeruskanDitolakAktif = semuaKspi
                    .where((p) =>
                        p.kspiMenungguReviewAwal &&
                        p.keputusanKadiv == Keputusan.tolak)
                    .toList();
                final siapTeruskanDitolakCluster = urutkanClusterPengaduan(
                  semuaKspi.where((p) => p.kspiMasukClusterDitolakKadiv),
                  (p) => p.kspiMenungguReviewAwal,
                );
                final reviewAwalAktif = semuaKspi
                    .where((p) => p.kspiMenungguPilihEksekutor)
                    .toList();
                final reviewAwalCluster = urutkanClusterPengaduan(
                  semuaKspi.where((p) => p.kspiMasukClusterPilihEksekutor),
                  (p) => p.kspiMenungguPilihEksekutor,
                );
                final reviewHasilAktif = semuaKspi
                    .where((p) => p.kspiMenungguTinjauHasil)
                    .toList();
                final reviewHasilCluster = urutkanClusterPengaduan(
                  semuaKspi.where((p) => p.kspiMasukClusterTinjauHasil),
                  (p) => p.kspiMenungguTinjauHasil,
                );
                final tindakLanjutAktif = semuaKspi
                    .where((p) => p.kspiTindakLanjutAktif)
                    .toList();
                final tindakLanjutCluster = urutkanClusterPengaduan(
                  semuaKspi.where((p) => p.kspiMasukClusterTindakLanjut),
                  (p) => p.kspiTindakLanjutAktif,
                );
                final peninjauanAktif = semuaKspi
                    .where((p) => p.kspiPeninjauanAktif)
                    .toList();
                final peninjauanCluster = urutkanClusterPengaduan(
                  semuaKspi.where((p) => p.kspiMasukClusterPeninjauanKembali),
                  (p) => p.kspiPeninjauanAktif,
                );
                final dalamProsesLain = semuaKspi
                    .where((p) =>
                        !p.kspiMenungguReviewAwal &&
                        !p.kspiMenungguPilihEksekutor &&
                        !p.kspiMenungguTinjauHasil &&
                        !p.kspiTindakLanjutAktif &&
                        !p.kspiPeninjauanAktif &&
                        !p.status.isFinal)
                    .toList();
                final selesai = semuaKspi
                    .where((p) =>
                        p.status == PengaduanStatus.selesai ||
                        p.status == PengaduanStatus.arsip)
                    .toList();

                Widget listContent;
                switch (_clusterFilter) {
                  case _KspiClusterFilter.semua:
                    listContent = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSection(
                            'REVIEW AWAL — DITERIMA KADIV',
                            siapTeruskanDiterimaAktif,
                            _bukaTeruskanKeDirut,
                            'Belum ada pengaduan yang diterima Kadiv.',
                            'Tinjau & Verifikasi'),
                        _buildSection(
                            'REVIEW AWAL — DITOLAK KADIV',
                            siapTeruskanDitolakAktif,
                            _bukaTeruskanKeDirut,
                            'Belum ada pengaduan yang ditolak Kadiv.',
                            'Tinjau & Verifikasi'),
                        _buildSection(
                            'PILIH EKSEKUTOR INVESTIGASI',
                            reviewAwalAktif,
                            _bukaReviewAwal,
                            'Belum ada pengaduan siap ditugaskan.',
                            'Pilih Eksekutor'),
                        _buildSection(
                            'TINJAU HASIL INVESTIGASI',
                            reviewHasilAktif,
                            _bukaReviewHasil,
                            'Belum ada hasil investigasi masuk.',
                            'Tinjau Hasil'),
                        _buildSection(
                            'TINDAK LANJUT DITUGASKAN',
                            tindakLanjutAktif,
                            _bukaSelesaikanTindakLanjut,
                            'Tidak ada tindak lanjut yang ditugaskan.',
                            'Jalankan'),
                        _buildSection(
                            'PENINJAUAN KEMBALI DARI DIREKTUR',
                            peninjauanAktif,
                            _bukaPeninjauanKembali,
                            'Tidak ada permintaan peninjauan kembali.',
                            'Tindak Lanjuti'),
                        if (dalamProsesLain.isNotEmpty)
                          _buildSection(
                              'SEDANG DIPROSES DI TAHAP LAIN',
                              dalamProsesLain,
                              null,
                              '',
                              'Detail'),
                        if (selesai.isNotEmpty)
                          _buildSection(
                              'SELESAI & ARSIP',
                              selesai,
                              null,
                              '',
                              'Detail'),
                      ],
                    );
                    break;
                  case _KspiClusterFilter.diterimaKadiv:
                    listContent = siapTeruskanDiterimaCluster.isEmpty
                        ? _buildEmptyState('Belum ada pengaduan yang diterima Kadiv.')
                        : Column(
                            children: siapTeruskanDiterimaCluster
                                .map((p) => _buildPengaduanCard(
                                    p,
                                    p.kspiMenungguReviewAwal ? _bukaTeruskanKeDirut : null,
                                    p.kspiMenungguReviewAwal ? 'Tinjau & Verifikasi' : 'Detail'))
                                .toList(),
                          );
                    break;
                  case _KspiClusterFilter.ditolakKadiv:
                    listContent = siapTeruskanDitolakCluster.isEmpty
                        ? _buildEmptyState('Belum ada pengaduan yang ditolak Kadiv.')
                        : Column(
                            children: siapTeruskanDitolakCluster
                                .map((p) => _buildPengaduanCard(
                                    p,
                                    p.kspiMenungguReviewAwal ? _bukaTeruskanKeDirut : null,
                                    p.kspiMenungguReviewAwal ? 'Tinjau & Verifikasi' : 'Detail'))
                                .toList(),
                          );
                    break;
                  case _KspiClusterFilter.pilihEksekutor:
                    listContent = reviewAwalCluster.isEmpty
                        ? _buildEmptyState('Belum ada pengaduan siap ditugaskan.')
                        : Column(
                            children: reviewAwalCluster
                                .map((p) => _buildPengaduanCard(
                                    p,
                                    p.kspiMenungguPilihEksekutor ? _bukaReviewAwal : null,
                                    p.kspiMenungguPilihEksekutor ? 'Pilih Eksekutor' : 'Detail'))
                                .toList(),
                          );
                    break;
                  case _KspiClusterFilter.tinjauHasil:
                    listContent = reviewHasilCluster.isEmpty
                        ? _buildEmptyState('Belum ada hasil investigasi masuk.')
                        : Column(
                            children: reviewHasilCluster
                                .map((p) => _buildPengaduanCard(
                                    p,
                                    p.kspiMenungguTinjauHasil ? _bukaReviewHasil : null,
                                    p.kspiMenungguTinjauHasil ? 'Tinjau Hasil' : 'Detail'))
                                .toList(),
                          );
                    break;
                  case _KspiClusterFilter.tindakLanjut:
                    listContent = tindakLanjutCluster.isEmpty
                        ? _buildEmptyState('Tidak ada tindak lanjut yang ditugaskan.')
                        : Column(
                            children: tindakLanjutCluster
                                .map((p) => _buildPengaduanCard(
                                    p,
                                    p.kspiTindakLanjutAktif ? _bukaSelesaikanTindakLanjut : null,
                                    p.kspiTindakLanjutAktif ? 'Jalankan' : 'Detail'))
                                .toList(),
                          );
                    break;
                  case _KspiClusterFilter.peninjauanKembali:
                    listContent = peninjauanCluster.isEmpty
                        ? _buildEmptyState('Tidak ada permintaan peninjauan kembali.')
                        : Column(
                            children: peninjauanCluster
                                .map((p) => _buildPengaduanCard(
                                    p,
                                    p.kspiPeninjauanAktif
                                        ? (p.status == PengaduanStatus.menungguPilihEksekutor
                                            ? _bukaReviewAwal
                                            : _bukaPeninjauanKembali)
                                        : null,
                                    p.kspiPeninjauanAktif
                                        ? (p.status == PengaduanStatus.menungguPilihEksekutor
                                            ? 'Pilih Eksekutor'
                                            : 'Tindak Lanjuti')
                                        : 'Detail'))
                                .toList(),
                          );
                    break;
                  case _KspiClusterFilter.selesai:
                    listContent = selesai.isEmpty
                        ? _buildEmptyState('Belum ada pengaduan selesai atau diarsipkan.')
                        : Column(
                            children: selesai
                                .map((p) => _buildPengaduanCard(p, null, 'Detail'))
                                .toList(),
                          );
                    break;
                }

                content = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildClusterBar(
                      countSemua: semuaKspi.length,
                      countDiterimaKadiv: siapTeruskanDiterimaCluster.length,
                      countDitolakKadiv: siapTeruskanDitolakCluster.length,
                      countPilihEksekutor: reviewAwalCluster.length,
                      countTinjauHasil: reviewHasilCluster.length,
                      countTindakLanjut: tindakLanjutCluster.length,
                      countPeninjauanKembali: peninjauanCluster.length,
                      countSelesai: selesai.length,
                    ),
                    listContent,
                  ],
                );
              } else {
                final menungguPetugasAktif = semuaTpdpk
                    .where((p) => p.tpdpkMenungguPetugas)
                    .toList();
                final menungguPetugasCluster = urutkanClusterPengaduan(
                  semuaTpdpk.where((p) => p.tpdpkMasukClusterMenungguPetugas),
                  (p) => p.tpdpkMenungguPetugas,
                );
                final berjalanAktif = semuaTpdpk
                    .where((p) => p.tpdpkInvestigasiAktif)
                    .toList();
                final berjalanCluster = urutkanClusterPengaduan(
                  semuaTpdpk.where((p) => p.tpdpkMasukClusterInvestigasi),
                  (p) => p.tpdpkInvestigasiAktif,
                );
                final revisi = semuaTpdpk
                    .where((p) => p.tpdpkPerluRevisi)
                    .toList();
                final tindakLanjutAktif = semuaTpdpk
                    .where((p) => p.tpdpkTindakLanjutAktif)
                    .toList();
                final tindakLanjutCluster = urutkanClusterPengaduan(
                  semuaTpdpk.where((p) => p.tpdpkMasukClusterTindakLanjut),
                  (p) => p.tpdpkTindakLanjutAktif,
                );
                final prosesLanjutanTpdpk = semuaTpdpk
                    .where((p) =>
                        !p.tpdpkMenungguPetugas &&
                        !p.tpdpkInvestigasiAktif &&
                        !p.tpdpkPerluRevisi &&
                        !p.tpdpkTindakLanjutAktif &&
                        !p.status.isFinal)
                    .toList();
                final selesai = semuaTpdpk
                    .where((p) =>
                        p.status == PengaduanStatus.selesai ||
                        p.status == PengaduanStatus.arsip)
                    .toList();

                Widget listContent;
                switch (_tpdpkClusterFilter) {
                  case _TpdpkClusterFilter.semua:
                    listContent = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSection(
                          'MENUNGGU PENUGASAN PETUGAS',
                          menungguPetugasAktif,
                          (p) => _bukaPilihPetugasTpdpk(p),
                          'Tidak ada tugas baru.',
                          'Tetapkan Petugas',
                        ),
                        _buildSection(
                          'INVESTIGASI BERJALAN',
                          berjalanAktif,
                          (p) => _bukaKirimHasilTpdpk(p, revisi: false),
                          'Tidak ada investigasi berjalan.',
                          'Kirim Hasil',
                        ),
                        _buildSection(
                          'PERLU REVISI (DIKEMBALIKAN KSPI)',
                          revisi,
                          _bukaRevisiTpdpk,
                          'Tidak ada revisi yang diminta.',
                          'Kirim Ulang',
                        ),
                        _buildSection(
                          'TINDAK LANJUT DARI DIREKTUR',
                          tindakLanjutAktif,
                          (p) => _bukaSelesaikanTindakLanjutTpdpk(p),
                          'Tidak ada tindak lanjut yang ditugaskan.',
                          'Selesaikan',
                        ),
                        if (prosesLanjutanTpdpk.isNotEmpty)
                          _buildSection(
                            'HASIL TERKIRIM / PROSES LANJUT',
                            prosesLanjutanTpdpk,
                            null,
                            '',
                            'Detail',
                          ),
                        if (selesai.isNotEmpty)
                          _buildSection(
                            'SELESAI & ARSIP',
                            selesai,
                            null,
                            '',
                            'Detail',
                          ),
                      ],
                    );
                    break;
                  case _TpdpkClusterFilter.menungguPetugas:
                    listContent = menungguPetugasCluster.isEmpty
                        ? _buildEmptyState('Tidak ada tugas penugasan baru.')
                        : Column(
                            children: menungguPetugasCluster
                                .map((p) => _buildPengaduanCard(
                                    p,
                                    p.tpdpkMenungguPetugas
                                        ? (item) => _bukaPilihPetugasTpdpk(item)
                                        : null,
                                    p.tpdpkMenungguPetugas
                                        ? 'Tetapkan Petugas'
                                        : 'Detail'))
                                .toList(),
                          );
                    break;
                  case _TpdpkClusterFilter.investigasi:
                    listContent = berjalanCluster.isEmpty
                        ? _buildEmptyState('Tidak ada investigasi berjalan.')
                        : Column(
                            children: berjalanCluster
                                .map((p) => _buildPengaduanCard(
                                    p,
                                    p.tpdpkInvestigasiAktif
                                        ? (item) => _bukaKirimHasilTpdpk(item, revisi: false)
                                        : null,
                                    p.tpdpkInvestigasiAktif
                                        ? 'Kirim Hasil'
                                        : 'Detail'))
                                .toList(),
                          );
                    break;
                  case _TpdpkClusterFilter.revisi:
                    listContent = revisi.isEmpty
                        ? _buildEmptyState('Tidak ada revisi yang diminta.')
                        : Column(
                            children: revisi
                                .map((p) => _buildPengaduanCard(
                                    p, _bukaRevisiTpdpk, 'Kirim Ulang'))
                                .toList(),
                          );
                    break;
                  case _TpdpkClusterFilter.tindakLanjut:
                    listContent = tindakLanjutCluster.isEmpty
                        ? _buildEmptyState('Tidak ada tindak lanjut yang ditugaskan.')
                        : Column(
                            children: tindakLanjutCluster
                                .map((p) => _buildPengaduanCard(
                                    p,
                                    p.tpdpkTindakLanjutAktif
                                        ? (item) => _bukaSelesaikanTindakLanjutTpdpk(item)
                                        : null,
                                    p.tpdpkTindakLanjutAktif
                                        ? 'Selesaikan'
                                        : 'Detail'))
                                .toList(),
                          );
                    break;
                  case _TpdpkClusterFilter.selesai:
                    listContent = selesai.isEmpty
                        ? _buildEmptyState('Belum ada pengaduan selesai atau diarsipkan.')
                        : Column(
                            children: selesai
                                .map((p) => _buildPengaduanCard(p, null, 'Detail'))
                                .toList(),
                          );
                    break;
                }

                content = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTpdpkClusterBar(
                      countSemua: semuaTpdpk.length,
                      countMenungguPetugas: menungguPetugasCluster.length,
                      countInvestigasi: berjalanCluster.length,
                      countRevisi: revisi.length,
                      countTindakLanjut: tindakLanjutCluster.length,
                      countSelesai: selesai.length,
                    ),
                    listContent,
                  ],
                );
              }
            }

            final lists = snapshot.data ?? [[], []];
            final semuaKspi = lists.isNotEmpty ? lists[0] : <Pengaduan>[];
            final semuaTpdpk = lists.length > 1 ? lists[1] : <Pengaduan>[];
            final jumlahAktif = _activeRoleTab == 0 ? semuaKspi.length : semuaTpdpk.length;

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
                            child: _buildProfileCard(jumlahAktif),
                          ),
                          _buildDuaTombolTugasKspiDanTpdpk(),
                          const SizedBox(height: 18),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: MediaQuery.of(context).size.height * 0.45,
                            ),
                            child: content,
                          ),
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
    );
  }

  Widget _buildTopHeader(BuildContext context) {
    final isKspi = _activeRoleTab == 0;
    return RoleGlassTopHeader(
      user: widget.user,
      notificationRole: isKspi ? UserRole.kspi : UserRole.tpdpk,
      title: isKspi ? 'Tugas Penetapan Eksekutor' : 'Tugas Investigasi TPDPK',
      subtitle: isKspi
          ? 'Pilih eksekutor & tinjau hasil investigasi'
          : 'Jalankan & laporkan hasil investigasi',
      roleBadge: isKspi ? 'KSPI' : 'TPDPK',
      showBackButton: widget.showBackButton,
      onRefresh: _refresh,
      onLogout: _logout,
    );
  }

  /// Kartu kaca profil yang mengambang di atas header, meniru persis
  /// kartu jadwal pada dashboard pegawai (ukuran, radius, bayangan).
  Widget _buildProfileCard(int jumlah) {
    final isKspi = _activeRoleTab == 0;
    final roleName = isKspi ? 'Kepala SPI' : 'TPDPK';
    return RoleGlassProfileCard(
      user: widget.user,
      roleLabel: roleName,
      count: jumlah,
      countLabel: 'Perlu Aksi',
    );
  }

  Widget _buildDuaTombolTugasKspiDanTpdpk() => RoleGlassSwitcher(
        activeIndex: _activeRoleTab,
        onSelectFirst: () {
          if (_activeRoleTab != 0) setState(() => _activeRoleTab = 0);
        },
        onSelectSecond: () {
          if (_activeRoleTab != 1) setState(() => _activeRoleTab = 1);
        },
      );

  Widget _buildEmptyState(String text) => RoleGlassEmptyState(text: text);

  Widget _buildClusterBar({
    required int countSemua,
    required int countDiterimaKadiv,
    required int countDitolakKadiv,
    required int countPilihEksekutor,
    required int countTinjauHasil,
    required int countTindakLanjut,
    required int countPeninjauanKembali,
    required int countSelesai,
  }) {
    return RoleGlassClusterBar<_KspiClusterFilter>(
      selected: _clusterFilter,
      onSelected: (filter) => setState(() => _clusterFilter = filter),
      items: [
        RoleClusterChipItem(
          value: _KspiClusterFilter.semua,
          label: 'Semua',
          count: countSemua,
          icon: Icons.grid_view_rounded,
        ),
        RoleClusterChipItem(
          value: _KspiClusterFilter.diterimaKadiv,
          label: 'Diterima Kadiv',
          count: countDiterimaKadiv,
          icon: Icons.check_circle_outline_rounded,
        ),
        RoleClusterChipItem(
          value: _KspiClusterFilter.ditolakKadiv,
          label: 'Ditolak Kadiv',
          count: countDitolakKadiv,
          icon: Icons.highlight_off_rounded,
        ),
        RoleClusterChipItem(
          value: _KspiClusterFilter.pilihEksekutor,
          label: 'Pilih Eksekutor',
          count: countPilihEksekutor,
          icon: Icons.person_search_rounded,
        ),
        RoleClusterChipItem(
          value: _KspiClusterFilter.tinjauHasil,
          label: 'Tinjau Hasil',
          count: countTinjauHasil,
          icon: Icons.fact_check_rounded,
        ),
        RoleClusterChipItem(
          value: _KspiClusterFilter.tindakLanjut,
          label: 'Tindak Lanjut',
          count: countTindakLanjut,
          icon: Icons.build_circle_rounded,
        ),
        RoleClusterChipItem(
          value: _KspiClusterFilter.peninjauanKembali,
          label: 'Peninjauan Kembali',
          count: countPeninjauanKembali,
          icon: Icons.replay_rounded,
        ),
        RoleClusterChipItem(
          value: _KspiClusterFilter.selesai,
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
    Future<void> Function(Pengaduan)? onAksi,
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

  Widget _buildPengaduanCard(Pengaduan p,
      Future<void> Function(Pengaduan)? onAksi, String tombolLabel) {
    return RoleGlassPengaduanCard(
      pengaduan: p,
      user: widget.user,
      infoLines: [
        _activeRoleTab == 1 && p.petugasInvestigasi != null
            ? 'Petugas: ${p.petugasInvestigasi}'
            : 'Kategori: ${p.kategori}${p.kategoriDivisi != null ? ' · ${p.kategoriDivisi!.label}' : ''}',
      ],
      actionLabel: tombolLabel,
      onAksi: onAksi == null ? null : () => onAksi(p),
    );
  }
}