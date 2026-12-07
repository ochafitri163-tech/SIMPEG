import 'package:flutter/material.dart';
import '../../login_screen.dart';
import '../../models/pengaduan_model.dart';
import '../../models/pengaduan_service.dart';
import '../../models/user_role.dart';
import '../../widgets/role_guard.dart';
import '../../widgets/konfirmasi_dialog.dart';
import '../../widgets/glass_ui.dart';
import '../../widgets/role_task_glass.dart';

import '../../theme/app_colors.dart';
import '../../services/api_service.dart';
import '../kspi/dashboard_kspi_screen.dart';
import '../../widgets/media_lampiran_picker.dart';
import '../../widgets/pengumuman_card.dart';

enum _TpdpkClusterFilter {
  semua,
  menungguPetugas,
  investigasi,
  revisi,
  tindakLanjut,
  selesai,
}

/// Dashboard untuk role TPDPK — Tahap 3 & Tahap 4 (fungsional).
/// Data & aksi sudah terhubung ke Supabase lewat [PengaduanService].
class DashboardTpdpkScreen extends StatefulWidget {
  final AppUser user;
  final bool showBackButton;
  const DashboardTpdpkScreen({
    super.key,
    required this.user,
    this.showBackButton = true,
  });

  @override
  State<DashboardTpdpkScreen> createState() => _DashboardTpdpkScreenState();
}

class _DashboardTpdpkScreenState extends State<DashboardTpdpkScreen> {
  static const Color _navy = Color(0xFF0D2C6E);
  static const Color _accent = Color(0xFF2E86AB);

  late Future<List<Pengaduan>> _future;

  /// Cluster filter tab status pengaduan
  _TpdpkClusterFilter _clusterFilter = _TpdpkClusterFilter.semua;

  @override
  void initState() {
    super.initState();
    _future = PengaduanService.untukRoleSebagaiObjek(UserRole.tpdpk);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        periksaDanTampilkanPopupPengumuman(context, widget.user.role);
      }
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _future = PengaduanService.untukRoleSebagaiObjek(UserRole.tpdpk);
    });
    await _future;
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

  // ---------- 1. Pilih petugas investigasi (eksekutor = TPDPK) ----------
  Future<void> _bukaPilihPetugas(Pengaduan p) async {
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

  // ---------- 2. Kirim hasil investigasi + surat rekomendasi ----------
  Future<void> _bukaKirimHasil(Pengaduan p, {required bool revisi}) async {
    final hasilController =
        TextEditingController(text: revisi ? (p.hasilInvestigasi ?? '') : '');
    final rekomendasiController =
        TextEditingController(text: revisi ? (p.suratRekomendasi ?? '') : '');
    String hasilText = '';
    String rekomendasiText = '';
    String kesimpulanInvestigasi = p.kesimpulanInvestigasi ?? 'terbukti';
    String? errorHasil;
    // Lampiran hasil investigasi berupa media (foto/video/voice/dokumen),
    // bukan lagi teks bebas. Saat revisi, lampiran sebelumnya (jika ada)
    // dimuat ulang agar eksekutor bisa melengkapi, bukan mulai dari nol.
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
                            ? const Color(0xFF0284C7).withValues(alpha: 0.1)
                            : AppColors.surfaceMuted(context),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: kesimpulanInvestigasi == 'tidak_terbukti'
                              ? const Color(0xFF0284C7)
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
                                  ? const Color(0xFF0284C7)
                                  : AppColors.textPrimary(context),
                            )),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Hasil Investigasi (Foto / Dokumen) *',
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
            // Announcement banner jika bukti belum diinput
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
            const SizedBox(height: 10),
            TextField(
              controller: hasilController,
              maxLines: 3,
              decoration: roleGlassInputDecoration(
                ctx,
                labelText: 'Catatan temuan investigasi / fakta lapangan',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Surat Rekomendasi *',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    setSheetState(() {
                      if (kesimpulanInvestigasi == 'terbukti') {
                        rekomendasiController.text =
                            'Berdasarkan hasil investigasi dan bukti-bukti yang diperoleh di lapangan, terlapor terbukti melakukan pelanggaran sebagaimana diadukan. Direkomendasikan kepada Direktur Utama untuk meneruskan berkas ini kepada Bagian SDM guna penetapan Surat Putusan Sanksi disiplin sesuai peraturan kepegawaian yang berlaku.';
                      } else {
                        rekomendasiController.text =
                            'Berdasarkan hasil investigasi mendalam dan verifikasi bukti-bukti di lapangan, terlapor dinyatakan TIDAK TERBUKTI melakukan pelanggaran yang diadukan. Direkomendasikan kepada Direktur Utama untuk menerima hasil ini, mengarsipkan berkas pengaduan, dan memulihkan nama baik terlapor.';
                      }
                    });
                  },
                  icon: const Icon(Icons.description_outlined, size: 14),
                  label: const Text('Template',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF0284C7),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              controller: rekomendasiController,
              maxLines: 3,
              onChanged: (_) {
                if (errorHasil != null) {
                  setSheetState(() => errorHasil = null);
                }
              },
              decoration: roleGlassInputDecoration(
                ctx,
                labelText: 'Surat rekomendasi ke Dirut',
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
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (mediaController.foto.isEmpty &&
                      mediaController.dokumen.isEmpty &&
                      mediaController.isEmpty) {
                    setSheetState(() {
                      errorHasil =
                          'Foto bukti investigasi belum diinput! Harap lampirkan bukti foto atau dokumen hasil investigasi.';
                    });
                    _showSnack(
                        'Foto bukti investigasi belum diinput! Harap lampirkan bukti foto atau dokumen pendukung.',
                        const Color(0xFFE74C3C));
                    return;
                  }
                  if (rekomendasiController.text.trim().isEmpty) {
                    setSheetState(() {
                      errorHasil =
                          'Surat rekomendasi wajib diisi.';
                    });
                    return;
                  }
                  hasilText = hasilController.text.trim();
                  rekomendasiText = rekomendasiController.text.trim();
                  Navigator.pop(ctx, true);
                },
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(revisi ? 'Kirim ke KSPI' : 'Kirim ke Dirut'),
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
      judul: revisi ? 'Konfirmasi Kirim Revisi' : 'Konfirmasi Kirim Hasil Investigasi',
      pesan: revisi
          ? 'Apakah Anda yakin ingin mengirim revisi hasil investigasi pengaduan No. ${p.nomorPengaduan} ke KSPI?'
          : 'Apakah Anda yakin ingin mengirim hasil investigasi (Kesimpulan: ${kesimpulanInvestigasi == "terbukti" ? "TERBUKTI" : "TIDAK TERBUKTI"}) pengaduan No. ${p.nomorPengaduan} ini ke Direktur Utama?',
      labelKonfirmasi: revisi ? 'Ya, Kirim Revisi' : 'Ya, Kirim ke Dirut',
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

  Widget _infoBlok(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: AppColors.surfaceMuted(context),
          borderRadius: BorderRadius.circular(10)),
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

  Future<void> _bukaSelesaikanTindakLanjut(Pengaduan p) async {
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
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: AppColors.surfaceMuted(context),
                        borderRadius: BorderRadius.circular(10)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Instruksi Direktur',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary(context))),
                        const SizedBox(height: 4),
                        Text(p.tindakLanjutDiminta ?? '-',
                            style: const TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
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

  @override
  Widget build(BuildContext context) {
    if (widget.user.role == UserRole.kspi ||
        widget.user.role == UserRole.tpdpk ||
        widget.user.nik == '1711161' ||
        widget.user.name.toLowerCase().contains('dodi')) {
      return DashboardKspiScreen(
        user: widget.user,
        showBackButton: widget.showBackButton,
        initialTab: 1,
      );
    }
    return RoleGuard(
      user: widget.user,
      allowedRoles: const [UserRole.tpdpk, UserRole.kspi],
      child: Scaffold(
        backgroundColor: roleGlassScaffoldBackground(context),
        // Header & kartu profil sekarang ikut discroll dalam satu ListView
        // (tidak lagi sticky), dan kartu profil diletakkan dalam Stack agar
        // selalu tampil di depan header biru (tidak lagi ketimpa/clip).
        body: GlassAtmosphere(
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
                ..sort((a, b) => b.tanggalPengaduan.compareTo(a.tanggalPengaduan));
              final menungguPetugasAktif = semua
                  .where((p) => p.tpdpkMenungguPetugas)
                  .toList();
              final menungguPetugasCluster = urutkanClusterPengaduan(
                semua.where((p) => p.tpdpkMasukClusterMenungguPetugas),
                (p) => p.tpdpkMenungguPetugas,
              );
              final berjalanAktif = semua
                  .where((p) => p.tpdpkInvestigasiAktif)
                  .toList();
              final berjalanCluster = urutkanClusterPengaduan(
                semua.where((p) => p.tpdpkMasukClusterInvestigasi),
                (p) => p.tpdpkInvestigasiAktif,
              );
              final revisi = semua
                  .where((p) => p.tpdpkPerluRevisi)
                  .toList();
              final tindakLanjutAktif = semua
                  .where((p) => p.tpdpkTindakLanjutAktif)
                  .toList();
              final tindakLanjutCluster = urutkanClusterPengaduan(
                semua.where((p) => p.tpdpkMasukClusterTindakLanjut),
                (p) => p.tpdpkTindakLanjutAktif,
              );
              final prosesLanjutan = semua
                  .where((p) =>
                      !p.tpdpkMenungguPetugas &&
                      !p.tpdpkInvestigasiAktif &&
                      !p.tpdpkPerluRevisi &&
                      !p.tpdpkTindakLanjutAktif &&
                      !p.status.isFinal)
                  .toList();
              final selesai = semua
                  .where((p) =>
                      p.status == PengaduanStatus.selesai ||
                      p.status == PengaduanStatus.arsip)
                  .toList();

              Widget listContent;
              switch (_clusterFilter) {
                case _TpdpkClusterFilter.semua:
                  listContent = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSection(
                        'MENUNGGU PENUGASAN PETUGAS',
                        menungguPetugasAktif,
                        (p) => _bukaPilihPetugas(p),
                        'Tidak ada tugas baru.',
                        'Tetapkan Petugas',
                      ),
                      _buildSection(
                        'INVESTIGASI BERJALAN',
                        berjalanAktif,
                        (p) => _bukaKirimHasil(p, revisi: false),
                        'Tidak ada investigasi berjalan.',
                        'Kirim Hasil',
                      ),
                      _buildSection(
                        'PERLU REVISI (DIKEMBALIKAN KSPI)',
                        revisi,
                        (p) => _bukaKirimHasil(p, revisi: true),
                        'Tidak ada revisi yang diminta.',
                        'Kirim Ulang',
                      ),
                      _buildSection(
                        'TINDAK LANJUT DARI DIREKTUR',
                        tindakLanjutAktif,
                        (p) => _bukaSelesaikanTindakLanjut(p),
                        'Tidak ada tindak lanjut yang ditugaskan.',
                        'Selesaikan',
                      ),
                      if (prosesLanjutan.isNotEmpty)
                        _buildSection(
                          'HASIL TERKIRIM / PROSES LANJUT',
                          prosesLanjutan,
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
                                      ? (item) => _bukaPilihPetugas(item)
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
                                      ? (item) => _bukaKirimHasil(item, revisi: false)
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
                                  p, (item) => _bukaKirimHasil(item, revisi: true), 'Kirim Ulang'))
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
                                      ? (item) => _bukaSelesaikanTindakLanjut(item)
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
                  _buildClusterBar(
                    countSemua: semua.length,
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

            return RefreshIndicator(
              onRefresh: _refresh,
              // Struktur disamakan dengan dashboard pegawai: header & kartu
              // ada dalam satu Column yang discroll bersama (topbar ikut
              // ikut ke atas saat discroll, tidak lagi sticky), dan kartu
              // profil "mengambang" lewat Transform.translate — Column
              // tidak meng-clip contentnya seperti ListView, jadi kartu
              // selalu tampil di depan header, jarak/spacing pun sama
              // persis seperti kartu jadwal di dashboard pegawai.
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
                                snapshot.data?.length ?? 0),
                          ),
                          if (widget.user.role == UserRole.kspi)
                            _buildSwitcherKspiDanTpdpk(),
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
    );
  }

  Widget _buildTopHeader(BuildContext context) => RoleGlassTopHeader(
        user: widget.user,
        notificationRole: UserRole.tpdpk,
        title: 'Tugas Investigasi TPDPK',
        subtitle: 'Jalankan & laporkan hasil investigasi',
        roleBadge: 'TPDPK',
        showBackButton: widget.showBackButton,
        onRefresh: _refresh,
        onLogout: _logout,
      );

  Widget _buildSwitcherKspiDanTpdpk() => RoleGlassSwitcher(
        activeIndex: 1,
        onSelectFirst: () => Navigator.maybePop(context),
        onSelectSecond: () {},
      );

  /// Kartu kaca profil yang mengambang di atas header, meniru persis
  /// kartu jadwal pada dashboard pegawai (ukuran, radius, bayangan).
  Widget _buildProfileCard(int jumlah) => RoleGlassProfileCard(
        user: widget.user,
        roleLabel: widget.user.role.label,
        count: jumlah,
        countLabel: 'Perlu Aksi',
      );

  Widget _buildEmptyState(String text) => RoleGlassEmptyState(text: text);

  Widget _buildClusterBar({
    required int countSemua,
    required int countMenungguPetugas,
    required int countInvestigasi,
    required int countRevisi,
    required int countTindakLanjut,
    required int countSelesai,
  }) {
    return RoleGlassClusterBar<_TpdpkClusterFilter>(
      selected: _clusterFilter,
      onSelected: (filter) => setState(() => _clusterFilter = filter),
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
      infoLines: ['Petugas: ${p.petugasInvestigasi ?? '-'}'],
      actionLabel: tombolLabel,
      onAksi: onAksi == null ? null : () => onAksi(p),
    );
  }
}