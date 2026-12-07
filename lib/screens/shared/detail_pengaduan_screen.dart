import 'dart:ui';

import 'package:flutter/material.dart';
import '../../models/pengaduan_model.dart';
import '../../models/pengaduan_service.dart';
import '../../models/sk_sanksi_service.dart';
import '../../models/task_model.dart';
import '../../models/user_role.dart';
import '../../utils/lampiran_helper.dart';
import '../../widgets/glass_ui.dart';
import '../../widgets/media_lampiran_picker.dart';
import '../../widgets/konfirmasi_dialog.dart';
import '../../widgets/pegawai_picker_sheet.dart';
import '../../theme/app_colors.dart';
import '../sdm/terbitkan_sk_screen.dart';

/// Halaman detail satu pengaduan. Panel aksi di bagian bawah BERUBAH
/// otomatis tergantung role user & status pengaduan saat ini — jadi satu
/// screen ini dipakai oleh semua role (Kadiv, KSPI, TPDPK, Direktur, SDM).
class PengaduanDetailScreen extends StatefulWidget {
  final AppUser user;
  final int pengaduanId;
  final bool showAction;
  const PengaduanDetailScreen({
    super.key,
    required this.user,
    required this.pengaduanId,
    this.showAction = false,
  });

  @override
  State<PengaduanDetailScreen> createState() => _PengaduanDetailScreenState();
}

class _PengaduanDetailScreenState extends State<PengaduanDetailScreen> {
  static const Color navy = Color(0xFF0D2C6E);
  static const Color accent = Color(0xFF2E86AB);
  static const Color red = Color(0xFFE74C3C);
  static const Color green = Color(0xFF27AE60);
  Color get labelDark => AppColors.textPrimary(context);
  Color get hintGrey => AppColors.textSecondary(context);

  late Future<Pengaduan?> _future;
  bool _isProcessing = false;

  // Dipakai panel investigasi SPI / TPDPK.
  String _kesimpulanInvestigasi = 'terbukti';
  final MediaLampiranController _investigasiMedia = MediaLampiranController();
  final TextEditingController _hasilController = TextEditingController();
  final TextEditingController _rekomendasiController = TextEditingController();

  // Dipakai panel putusan sanksi SDM.
  final TextEditingController _nomorSuratController = TextEditingController();
  final TextEditingController _catatanSdmController = TextEditingController();
  String _selectedJenisSanksi = 'Teguran Tertulis';
  final MediaLampiranController _putusanMedia = MediaLampiranController();

  void _isiTemplateRekomendasi(Pengaduan p) {
    final nomor = p.nomorPengaduan;
    final terlapor = p.pihakTerlapor ?? 'Pihak Terlapor';
    final kategori = p.kategori;
    if (_kesimpulanInvestigasi == 'terbukti') {
      _rekomendasiController.text =
          'SURAT REKOMENDASI HASIL INVESTIGASI\n'
          'Nomor: REK/SPI/${DateTime.now().year}/${nomor.replaceAll(RegExp(r'[^0-9]'), '').padLeft(4, '0')}\n\n'
          'Berdasarkan hasil investigasi atas $nomor ($kategori) mengenai Sdr/i $terlapor, '
          'Tim Pemeriksa menyimpulkan bahwa dugaan pelanggaran TERBUKTI secara sah dan meyakinkan.\n\n'
          'REKOMENDASI:\n'
          '1. Menjatuhkan sanksi disiplin kepada Sdr/i $terlapor sesuai peraturan perusahaan.\n'
          '2. Meneruskan berkas perkara ke Bagian SDM untuk penetapan Surat Putusan Sanksi.\n'
          '3. Melakukan evaluasi berkala di unit kerja terkait.';
    } else {
      _rekomendasiController.text =
          'SURAT REKOMENDASI HASIL INVESTIGASI\n'
          'Nomor: REK/SPI/${DateTime.now().year}/${nomor.replaceAll(RegExp(r'[^0-9]'), '').padLeft(4, '0')}\n\n'
          'Berdasarkan hasil investigasi atas $nomor ($kategori) mengenai Sdr/i $terlapor, '
          'Tim Pemeriksa menyimpulkan bahwa dugaan pelanggaran TIDAK TERBUKTI dan tidak ditemukan bukti yang cukup.\n\n'
          'REKOMENDASI:\n'
          '1. Menghentikan proses pemeriksaan dan mengarsipkan pengaduan ini.\n'
          '2. Merehabilitasi dan memulihkan nama baik Sdr/i $terlapor.\n'
          '3. Menjaga kerahasiaan proses pengaduan.';
    }
  }

  @override
  void initState() {
    super.initState();
    _future = PengaduanService.detailLengkap(widget.pengaduanId);
  }

  void _reload() {
    setState(() {
      _future = PengaduanService.detailLengkap(widget.pengaduanId);
    });
  }

  @override
  void dispose() {
    _hasilController.dispose();
    _rekomendasiController.dispose();
    _nomorSuratController.dispose();
    _catatanSdmController.dispose();
    super.dispose();
  }

  void _showSnack(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _jalankan(Future<void> Function() aksi,
      {String sukses = 'Berhasil diproses.'}) async {
    setState(() => _isProcessing = true);
    try {
      await aksi();
      if (!mounted) return;
      _showSnack(sukses, green);
      _reload();
    } catch (e) {
      _showSnack('Gagal: $e', red);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  /// Dialog input catatan (opsional/wajib) sebelum konfirmasi aksi.
  Future<CatatanResult> _dialogCatatan({
    required String judul,
    String hint = 'Tambahkan catatan (opsional)...',
    bool wajib = false,
    String labelTombol = 'Konfirmasi',
    Color warnaTombol = accent,
  }) async {
    return showDialogCatatan(
      context: context,
      judul: judul,
      hint: hint,
      wajib: wajib,
      labelTombol: labelTombol,
      warnaTombol: warnaTombol,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0A101B) : const Color(0xFFF3F8FD),
      body: GlassAtmosphere(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: FutureBuilder<Pengaduan?>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: accent),
                    );
                  }
                  final p = snapshot.data;
                  if (p == null) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: GlassSurface(
                          enableBlur: true,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          child: Text(
                            'Pengaduan tidak ditemukan.',
                            style: TextStyle(color: labelDark, fontSize: 13),
                          ),
                        ),
                      ),
                    );
                  }
                  return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  children: [
                    _buildInfoCard(p),
                    const SizedBox(height: 16),
                    if (p.fotoBukti.isNotEmpty) ...[
                      _buildSectionTitle('Foto Bukti'),
                      const SizedBox(height: 8),
                      _buildFotoBukti(p),
                      const SizedBox(height: 16),
                    ],
                    _buildLampiranLain(p),
                    _buildSectionTitle('Riwayat Status'),
                    const SizedBox(height: 8),
                    _buildTimeline(p),
                    const SizedBox(height: 16),
                    if (p.adaDataPelaku) ...[
                      _buildPelakuCard(p),
                      const SizedBox(height: 16),
                    ],
                    _buildHasilInvestigasi(p),
                    _buildSuratPutusanSdm(p),
                    _buildKartuSk(p),
                    if (widget.showAction) ...[
                      const SizedBox(height: 20),
                      _buildActionPanel(p),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 12,
        20,
        20,
      ),
      decoration: BoxDecoration(
        color: navy,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.maybePop(context),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.20),
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detail Pengaduan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Informasi dan perkembangan laporan',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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

  Widget _buildInfoCard(Pengaduan p) {
    final bool showPelapor = _tampilkanInfoPelapor(p);
    final String namaPelapor = p.anonim ? 'Anonim' : p.namaPegawai;

    return GlassSurface(
      width: double.infinity,
      borderRadius: 22,
      blurSigma: 14,
      enableBlur: true,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Container(
            height: 5,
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
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: _glassSubDecoration(context, radius: 10),
                      child: Text(
                        p.nomorPengaduan,
                        style: TextStyle(
                          color: hintGrey,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.35,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: _glassSubDecoration(
                        context,
                        tint: p.status.color,
                        borderColor: p.status.color.withValues(alpha: 0.26),
                        radius: 20,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            p.status.icon,
                            size: 14,
                            color: p.status.color,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            p.status.label,
                            style: TextStyle(
                              color: p.status.color,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  p.judul,
                  style: TextStyle(
                    color: labelDark,
                    fontSize: 22,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.35,
                  ),
                ),
                const SizedBox(height: 9),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: _glassSubDecoration(
                    context,
                    tint: accent,
                    borderColor: accent.withValues(alpha: 0.24),
                    radius: 10,
                  ),
                  child: Text(
                    p.kategori,
                    style: const TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Divider(height: 1, color: AppColors.divider(context)),
                const SizedBox(height: 17),
                Text(
                  p.deskripsi,
                  style: TextStyle(
                    color: labelDark,
                    fontSize: 14,
                    height: 1.55,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 18),

                // Layout responsif: nama dan tanggal tidak dipaksa berada
                // dalam satu Row, sehingga tidak ada RIGHT OVERFLOW.
                LayoutBuilder(
                  builder: (context, constraints) {
                    final bool compact = constraints.maxWidth < 520;
                    final double itemWidth = compact
                        ? constraints.maxWidth
                        : (constraints.maxWidth - 12) / 2;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        if (showPelapor)
                          SizedBox(
                            width: itemWidth,
                            child: _buildInfoMeta(
                              icon: Icons.person_outline_rounded,
                              label: 'Pelapor',
                              value: namaPelapor,
                            ),
                          ),
                        SizedBox(
                          width: showPelapor ? itemWidth : constraints.maxWidth,
                          child: _buildInfoMeta(
                            icon: Icons.calendar_today_outlined,
                            label: 'Tanggal pengaduan',
                            value: formatTanggalIndonesia(
                              p.tanggalPengaduan,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                if (p.eksekutor != null) ...[
                  const SizedBox(height: 10),
                  _buildInfoMeta(
                    icon: Icons.assignment_ind_outlined,
                    label: 'Eksekutor investigasi',
                    value: p.eksekutor == Eksekutor.kadiv &&
                            p.eksekutorDivisiKadiv != null
                        ? p.eksekutorDivisiKadiv!.label
                        : p.eksekutor!.label,
                  ),
                ],
                if (p.petugasInvestigasi != null &&
                    p.petugasInvestigasi!.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _buildInfoMeta(
                    icon: Icons.groups_outlined,
                    label: 'Petugas investigasi',
                    value: p.petugasInvestigasi!.trim(),
                  ),
                ],
                if (p.eksekutorTindakLanjut != null) ...[
                  const SizedBox(height: 10),
                  _buildInfoMeta(
                    icon: Icons.engineering_outlined,
                    label: 'Eksekutor tindak lanjut',
                    value: p.eksekutorTindakLanjut!.label,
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

  BoxDecoration _glassSubDecoration(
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
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.white.withValues(alpha: 0.58));
    final Color border = borderColor ??
        (tint != null
            ? tint.withValues(alpha: isDark ? 0.30 : 0.22)
            : (isDark
                ? Colors.white.withValues(alpha: 0.11)
                : Colors.white.withValues(alpha: 0.85)));
    return BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border, width: borderWidth),
    );
  }

  InputDecoration _glassInputDecoration(
    BuildContext context, {
    String? hintText,
    EdgeInsetsGeometry? contentPadding,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderSide = BorderSide(
      color: isDark
          ? Colors.white.withValues(alpha: 0.14)
          : navy.withValues(alpha: 0.14),
    );
    return InputDecoration(
      hintText: hintText,
      filled: true,
      fillColor: isDark
          ? Colors.white.withValues(alpha: 0.06)
          : Colors.white.withValues(alpha: 0.68),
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
        borderSide: const BorderSide(color: accent, width: 1.5),
      ),
    );
  }

  Widget _buildInfoMeta({
    required IconData icon,
    required String label,
    required String value,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: _glassSubDecoration(
        context,
        radius: 14,
        borderColor: isDark
            ? Colors.white.withValues(alpha: 0.10)
            : accent.withValues(alpha: 0.14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassIconBox(
            icon: icon,
            color: accent,
            size: 36,
            iconSize: 17,
            borderRadius: 10,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: hintGrey,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  softWrap: true,
                  style: TextStyle(
                    color: labelDark,
                    fontSize: 12.5,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFotoBukti(Pengaduan p) {
    return SizedBox(
      height: 90,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: p.fotoBukti.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final url = p.fotoBukti[i];
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => LampiranHelper.bukaLampiran(
              context,
              url,
              fallbackName: 'Foto_Bukti_${i + 1}',
              forceImage: true,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LampiranHelper.buildImageWidget(
                url,
                width: 90,
                height: 90,
                fit: BoxFit.cover,
                errorBuilder: (context) => Container(
                  width: 90,
                  height: 90,
                  decoration: _glassSubDecoration(context, radius: 12),
                  child: Icon(Icons.broken_image_outlined, color: hintGrey),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLampiranLain(Pengaduan p) {
    final ada = p.videoBukti.isNotEmpty ||
        p.voiceNote.isNotEmpty ||
        p.dokumenPendukung.isNotEmpty;
    if (!ada) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Lampiran Lain'),
        const SizedBox(height: 8),
        if (p.videoBukti.isNotEmpty)
          _buildLampiranLinks('Video', p.videoBukti, Icons.videocam_rounded),
        if (p.voiceNote.isNotEmpty)
          _buildLampiranLinks('Voice Note', p.voiceNote, Icons.mic_rounded),
        if (p.dokumenPendukung.isNotEmpty)
          _buildLampiranLinks(
              'Dokumen', p.dokumenPendukung, Icons.attach_file_rounded),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildHasilInvestigasi(Pengaduan p) {
    final rounds = p.daftarHasilInvestigasi;
    if (rounds.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(
          rounds.length > 1
              ? 'Hasil Investigasi (${rounds.length} Putaran)'
              : 'Hasil Investigasi',
        ),
        const SizedBox(height: 8),
        ...rounds.asMap().entries.map((entry) {
          final idx = entry.key;
          final r = entry.value;
          final isLast = idx == rounds.length - 1;
          final isPk = r.jenisTahap == 'peninjauan_kembali';
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final badgeBg = isPk
              ? (isDark
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.16)
                  : const Color(0xFFFFF7ED))
              : (isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.65));
          final badgeFg = isPk
              ? (isDark ? const Color(0xFFFCD34D) : const Color(0xFFC2410C))
              : AppColors.textSecondary(context);

          return GlassSurface(
            width: double.infinity,
            margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
            padding: const EdgeInsets.all(14),
            borderRadius: 16,
            blurSigma: 12,
            enableBlur: true,
            tintColor: isPk ? const Color(0xFFF59E0B) : null,
            borderColor: isPk
                ? const Color(0xFFF59E0B).withValues(alpha: 0.35)
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          r.labelTahap,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: badgeFg,
                          ),
                        ),
                      ),
                    ),
                    if (r.tanggal != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        formatTanggalJam(r.tanggal!),
                        style: TextStyle(fontSize: 11, color: hintGrey),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                if (r.isTerbukti || r.isTidakTerbukti) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: r.isTerbukti
                          ? red.withValues(alpha: 0.08)
                          : const Color(0xFF0284C7).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: r.isTerbukti
                            ? red.withValues(alpha: 0.3)
                            : const Color(0xFF0284C7).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.isTerbukti
                              ? 'KESIMPULAN: TERBUKTI'
                              : 'KESIMPULAN: TIDAK TERBUKTI',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: r.isTerbukti
                                ? red
                                : const Color(0xFF0284C7),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          r.isTerbukti
                              ? 'Dugaan pelanggaran dinyatakan TERBUKTI pada putaran ini.'
                              : 'Dugaan pelanggaran dinyatakan TIDAK TERBUKTI pada putaran ini.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: r.isTerbukti ? red : hintGrey,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (r.catatanPeninjauanKembali != null &&
                    r.catatanPeninjauanKembali!.trim().isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: _glassSubDecoration(
                      context,
                      tint: const Color(0xFF0284C7),
                      borderColor:
                          const Color(0xFF0284C7).withValues(alpha: 0.28),
                      radius: 10,
                    ),
                    child: Text(
                      'Instruksi Peninjauan Kembali (Dirut): ${r.catatanPeninjauanKembali!.trim()}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF93C5FD)
                            : const Color(0xFF1D4ED8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (r.petugasInvestigasi != null &&
                    r.petugasInvestigasi!.trim().isNotEmpty) ...[
                  Text(
                    'Tim Investigator: ${r.petugasInvestigasi!.trim()}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: hintGrey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (r.hasilInvestigasi != null &&
                    r.hasilInvestigasi!.trim().isNotEmpty) ...[
                  Text('Temuan / Fakta Lapangan',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: labelDark)),
                  const SizedBox(height: 4),
                  Text(r.hasilInvestigasi!,
                      style: TextStyle(
                          fontSize: 12.5, color: labelDark, height: 1.4)),
                  const SizedBox(height: 10),
                ],
                if (r.suratRekomendasi != null &&
                    r.suratRekomendasi!.trim().isNotEmpty) ...[
                  Text('Surat Rekomendasi',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: labelDark)),
                  const SizedBox(height: 4),
                  Text(r.suratRekomendasi!,
                      style: TextStyle(
                          fontSize: 12.5, color: labelDark, height: 1.4)),
                  const SizedBox(height: 10),
                ],
                if (r.investigasiFoto.isNotEmpty)
                  _buildLampiranLinks(
                      'Foto (${r.labelTahap})', r.investigasiFoto, Icons.image_rounded),
                if (r.investigasiVideo.isNotEmpty)
                  _buildLampiranLinks(
                      'Video (${r.labelTahap})', r.investigasiVideo, Icons.videocam_rounded),
                if (r.investigasiVoice.isNotEmpty)
                  _buildLampiranLinks(
                      'Voice Note (${r.labelTahap})', r.investigasiVoice, Icons.mic_rounded),
                if (r.investigasiDokumen.isNotEmpty)
                  _buildLampiranLinks(
                      'Dokumen (${r.labelTahap})', r.investigasiDokumen, Icons.attach_file_rounded),
              ],
            ),
          );
        }),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSuratPutusanSdm(Pengaduan p) {
    if (!p.adaPutusanSdm) return const SizedBox.shrink();
    var noSurat = p.nomorSuratPutusan;
    var sanksi = p.jenisSanksi;
    if ((noSurat == null || noSurat.isEmpty) && p.catatanSdm != null) {
      final reg = RegExp(r'(SK-[\w-]+)', caseSensitive: false);
      final m = reg.firstMatch(p.catatanSdm!);
      if (m != null) noSurat = m.group(1);
      if (sanksi == null || sanksi.isEmpty) {
        if (p.catatanSdm!.contains('Penurunan Jabatan')) {
          sanksi = 'Penurunan Jabatan';
        } else if (p.catatanSdm!.contains('Penurunan Golongan')) {
          sanksi = 'Penurunan Golongan';
        } else if (p.catatanSdm!.contains('Teguran Tertulis')) {
          sanksi = 'Teguran Tertulis';
        } else if (p.catatanSdm!.contains('Pemotongan Tunjangan')) {
          sanksi = 'Pemotongan Tunjangan';
        } else if (p.catatanSdm!.contains('Skorsing')) {
          sanksi = 'Skorsing';
        } else if (p.catatanSdm!.contains('Pemberhentian')) {
          sanksi = 'Pemberhentian';
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Surat Putusan Sanksi SDM'),
        const SizedBox(height: 8),
        GlassSurface(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          borderRadius: 18,
          blurSigma: 12,
          enableBlur: true,
          tintColor: const Color(0xFF0284C7),
          borderColor: const Color(0xFF0284C7).withValues(alpha: 0.32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.assignment_turned_in_rounded,
                            size: 16, color: Color(0xFF0284C7)),
                        SizedBox(width: 6),
                        Text(
                          'Keputusan Resmi SDM',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (noSurat != null && noSurat.isNotEmpty) ...[
                Text('Nomor Surat Putusan',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: hintGrey)),
                const SizedBox(height: 3),
                Text(
                  noSurat,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: labelDark),
                ),
                const SizedBox(height: 10),
              ],
              if (sanksi != null && sanksi.isNotEmpty) ...[
                Text('Jenis Sanksi yang Dikenakan',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: hintGrey)),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: red.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: red.withValues(alpha: 0.2)),
                  ),
                  child: Text(
                    sanksi,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: red,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (p.tanggalSuratPutusan != null) ...[
                Text('Tanggal Penetapan',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: hintGrey)),
                const SizedBox(height: 3),
                Text(
                  formatTanggalJam(p.tanggalSuratPutusan!),
                  style: TextStyle(fontSize: 12.5, color: labelDark),
                ),
                const SizedBox(height: 10),
              ],
              if (p.catatanSdm != null && p.catatanSdm!.isNotEmpty) ...[
                Text('Catatan / Diktum SDM',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: hintGrey)),
                const SizedBox(height: 3),
                Text(
                  p.catatanSdm!,
                  style: TextStyle(fontSize: 12.5, color: labelDark, height: 1.4),
                ),
                const SizedBox(height: 12),
              ],
              if (p.fileSuratPutusan != null &&
                  p.fileSuratPutusan!.isNotEmpty) ...[
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: () => _bukaUrl(p.fileSuratPutusan!),
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('Unduh / Buka Dokumen Putusan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildLampiranLinks(String label, List<String> urls, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: labelDark)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (int i = 0; i < urls.length; i++)
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _bukaUrl(urls[i]),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: _glassSubDecoration(
                      context,
                      tint: accent,
                      borderColor: accent.withValues(alpha: 0.3),
                      radius: 10,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 14, color: accent),
                        const SizedBox(width: 6),
                        Text('$label ${i + 1}',
                            style: const TextStyle(
                                fontSize: 11.5,
                                color: accent,
                                fontWeight: FontWeight.w600)),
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

  Future<void> _bukaUrl(String url) async {
    await LampiranHelper.bukaLampiran(context, url);
  }

  /// Kartu info pelaku/pihak yang diadukan (Nama, NIK, Jabatan) — selalu
  /// ditampilkan mencolok di bagian atas, terlihat oleh semua role.
  Widget _buildPelakuCard(Pengaduan p) {
    return GlassSurface(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      blurSigma: 12,
      enableBlur: true,
      tintColor: red,
      borderColor: red.withValues(alpha: 0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              GlassIconBox(
                icon: Icons.report_gmailerrorred_rounded,
                color: red,
                size: 36,
                iconSize: 18,
                borderRadius: 10,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pihak Terlapor (Yang Diadukan)',
                      style: TextStyle(
                        color: red,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Data pegawai yang dilaporkan dalam pengaduan ini',
                      style: TextStyle(
                        color: Color(0xFF9E4040),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (p.pihakTerlapor != null && p.pihakTerlapor!.trim().isNotEmpty)
            _buildPelakuRow('Nama', p.pihakTerlapor!.trim()),
          if (p.nikPelaku != null && p.nikPelaku!.trim().isNotEmpty)
            _buildPelakuRow('NIK', p.nikPelaku!.trim()),
          if (p.jabatanPelaku != null && p.jabatanPelaku!.trim().isNotEmpty)
            _buildPelakuRow('Jabatan', p.jabatanPelaku!.trim()),
        ],
      ),
    );
  }

  Widget _buildPelakuRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 74,
            child: Text(
              label,
              style: TextStyle(
                color: hintGrey,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              softWrap: true,
              style: TextStyle(
                color: labelDark,
                fontSize: 13.5,
                height: 1.3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(text,
        style: TextStyle(
            fontSize: 13.5, fontWeight: FontWeight.bold, color: labelDark));
  }

  /// SK Sanksi yang terbit dari pengaduan ini (kalau ada). Ditampilkan
  /// untuk semua role agar pegawai terlapor, pelapor, dan manajemen bisa
  /// melihat dan membuka seluruh dokumen yang diinput oleh SDM.
  Widget _buildKartuSk(Pengaduan p) {
    final pengId = p.supabaseId ?? widget.pengaduanId;
    return FutureBuilder<List<SkSanksi>>(
      future: SkSanksiService.untukPengaduan(pengId),
      builder: (context, snap) {
        final list = snap.data ?? const <SkSanksi>[];
        if (list.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('SK Sanksi Terbit'),
            const SizedBox(height: 8),
            ...list.map((sk) => GlassSurface(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  borderRadius: 18,
                  blurSigma: 12,
                  enableBlur: true,
                  tintColor: green,
                  borderColor: green.withValues(alpha: 0.32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: green.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.gavel_rounded, size: 16, color: green),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              sk.nomorSk,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: labelDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${sk.jenisSanksi} \u00b7 ${sk.tingkat}'
                        '${sk.perubahanJabatan != null ? ' \u00b7 ${sk.perubahanJabatan}' : ''}',
                        style: TextStyle(fontSize: 12.5, color: hintGrey),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${sk.totalBerkas} berkas'
                        '${sk.dokumenLengkap ? ' \u00b7 dokumen wajib lengkap' : ' \u00b7 dokumen wajib BELUM lengkap'}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: sk.dokumenLengkap ? green : red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Divider(height: 1, color: AppColors.divider(context)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            sk.dokumenLengkap
                                ? Icons.folder_special_rounded
                                : Icons.folder_open_rounded,
                            size: 15,
                            color: green,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Berkas Dokumen yang Diinput SDM (${sk.totalBerkas}):',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: labelDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (final jenis in JenisDokumenSk.values)
                        _buildSkDokumenItem(jenis.label, sk.dokumen[jenis] ?? const []),
                      for (final tambahan in sk.tambahan)
                        if (tambahan.berkas.isNotEmpty)
                          _buildSkDokumenItem(tambahan.judul, tambahan.berkas, isTambahan: true),
                    ],
                  ),
                )),
          ],
        );
      },
    );
  }

  Widget _buildSkDokumenItem(
    String judul,
    List<String> berkas, {
    bool isTambahan = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isTambahan
                    ? Icons.attach_file_rounded
                    : berkas.isEmpty
                        ? Icons.error_outline_rounded
                        : Icons.check_circle_rounded,
                size: 14,
                color: isTambahan
                    ? accent
                    : berkas.isEmpty
                        ? red
                        : green,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  judul,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: labelDark,
                  ),
                ),
              ),
              if (berkas.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: (isTambahan ? accent : green).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${berkas.length} berkas',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isTambahan ? accent : green,
                    ),
                  ),
                ),
            ],
          ),
          if (berkas.isEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 20, top: 4),
              child: Text(
                'Belum diunggah.',
                style: TextStyle(fontSize: 11, color: hintGrey),
              ),
            )
          else
            for (int i = 0; i < berkas.length; i++)
              Padding(
                padding: const EdgeInsets.only(left: 20, top: 6),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _bukaUrl(berkas[i]),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: _glassSubDecoration(context, radius: 10),
                      child: Row(
                        children: [
                          Icon(
                            _isPdf(berkas[i])
                                ? Icons.picture_as_pdf_outlined
                                : _isGambar(berkas[i])
                                    ? Icons.image_outlined
                                    : Icons.description_outlined,
                            size: 15,
                            color: accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _namaFile(berkas[i]),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: labelDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Buka',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: accent,
                                  ),
                                ),
                                SizedBox(width: 3),
                                Icon(Icons.open_in_new_rounded, size: 12, color: accent),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  bool _isGambar(String url) => LampiranHelper.isImageUrl(url);

  bool _isPdf(String url) => LampiranHelper.isPdfUrl(url);

  String _namaFile(String url) => LampiranHelper.extractFileName(url);

  Widget _buildTimeline(Pengaduan p) {
    if (p.riwayatStatus.isEmpty) {
      return GlassSurface(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        borderRadius: 18,
        blurSigma: 12,
        enableBlur: true,
        child: Text(
          'Belum ada riwayat.',
          style: TextStyle(fontSize: 12.5, color: hintGrey),
        ),
      );
    }
    return GlassSurface(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
      borderRadius: 20,
      blurSigma: 12,
      enableBlur: true,
      child: Column(
        children: [
          for (int i = 0; i < p.riwayatStatus.length; i++)
            _buildTimelineItem(
              p.riwayatStatus[i],
              isLast: i == p.riwayatStatus.length - 1,
            ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(
    StatusHistoryEntry h, {
    required bool isLast,
  }) {
    final String cleanAksi = h.aksi.replaceAll('•', '-').replaceAll('·', '-');
    return Stack(
      children: [
        if (!isLast)
          Positioned(
            left: 8,
            top: 18,
            bottom: 0,
            child: Container(
              width: 2,
              color: AppColors.divider(context),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 18,
              height: 18,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: h.status.color.withValues(alpha: 0.13),
                shape: BoxShape.circle,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: h.status.color,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 16 : 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cleanAksi,
                      softWrap: true,
                      style: TextStyle(
                        color: labelDark,
                        fontSize: 13.5,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 5,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 13,
                          color: hintGrey,
                        ),
                        Text(
                          '${h.oleh}${h.role != null ? ' (${h.role!.label})' : ''}',
                          softWrap: true,
                          style: TextStyle(
                            color: hintGrey,
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                        Text(
                          '·',
                          style: TextStyle(
                            color: hintGrey,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          formatTanggalJam(h.tanggal),
                          softWrap: true,
                          style: TextStyle(
                            color: hintGrey,
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                    if (h.keterangan != null &&
                        h.keterangan!.trim().isNotEmpty &&
                        !h.keterangan!.trim().startsWith('Pelaku diadukan:')) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted(context),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.divider(context),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.comment_outlined,
                              size: 14,
                              color: hintGrey,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                h.keterangan!
                                    .trim()
                                    .replaceAll('•', '-')
                                    .replaceAll('·', '-'),
                                softWrap: true,
                                style: TextStyle(
                                  color: labelDark,
                                  fontSize: 12,
                                  height: 1.4,
                                  fontStyle: FontStyle.italic,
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
          ],
        ),
      ],
    );
  }

  // =========================================================
  // PANEL AKSI — berubah sesuai role & status.
  // =========================================================
  Widget _buildActionPanel(Pengaduan p) {
    final role = widget.user.role;
    final oleh = widget.user.name;
    Widget? panel;

    if (role == UserRole.kadivKategori) {
      if (p.kadivPerluVerifikasi) {
        panel = _panelVerifikasiKadiv(p, oleh);
      } else if (p.status == PengaduanStatus.investigasiBerjalan ||
          p.status == PengaduanStatus.revisiInvestigasi) {
        panel = _panelKirimHasilInvestigasi(p, oleh, UserRole.kadivKategori);
      } else if (p.status == PengaduanStatus.tindakLanjutBerjalan &&
          p.eksekutorTindakLanjut == Eksekutor.kadiv) {
        panel = _panelSelesaikanTindakLanjut(p, oleh, UserRole.kadivKategori);
      }
    } else if (role == UserRole.kspi) {
      if (p.status == PengaduanStatus.reviewKspi) {
        panel = _panelTeruskanKeDirut(p, oleh);
      } else if (p.status == PengaduanStatus.menungguPilihEksekutor ||
          p.status == PengaduanStatus.peninjauanKembali) {
        panel = _panelKspiPilihEksekutor(p, oleh);
      } else if ((p.status == PengaduanStatus.investigasiBerjalan ||
              p.status == PengaduanStatus.revisiInvestigasi) &&
          (widget.user.nik == '1711161' ||
              widget.user.name.toLowerCase().contains('dodi'))) {
        panel = _panelKirimHasilInvestigasi(p, oleh, UserRole.tpdpk);
      } else if (p.status == PengaduanStatus.tindakLanjutBerjalan &&
          p.eksekutorTindakLanjut == Eksekutor.kspi) {
        panel = _panelSelesaikanTindakLanjut(p, oleh, UserRole.kspi);
      }
    } else if (role == UserRole.tpdpk) {
      if (p.status == PengaduanStatus.menungguInvestigasi ||
          p.status == PengaduanStatus.investigasiBerjalan ||
          p.status == PengaduanStatus.revisiInvestigasi) {
        panel = _panelKirimHasilInvestigasi(p, oleh, UserRole.tpdpk);
      } else if (p.status == PengaduanStatus.tindakLanjutBerjalan &&
          p.eksekutorTindakLanjut == Eksekutor.tpdpk) {
        panel = _panelSelesaikanTindakLanjut(p, oleh, UserRole.tpdpk);
      }
    } else if (role == UserRole.direktur) {
      if (p.status == PengaduanStatus.menungguDirutTahap1) {
        panel = _panelTerimaTolak(
          judul: 'Persetujuan Tahap 1 — Layak Diinvestigasi?',
          nomorPengaduan: p.nomorPengaduan,
          onTerima: () => _jalankan(
            () => PengaduanService.dirutTahap1Aksi(
              pengaduanId: p.supabaseId!,
              oleh: oleh,
              keputusan: Keputusan.terima,
            ),
            sukses: 'Disetujui, diteruskan ke KSPI untuk penunjukan eksekutor.',
          ),
          onTolak: () async {
            final res = await _dialogCatatan(
              judul: 'Alasan Menolak',
              wajib: true,
              labelTombol: 'Tolak & Arsipkan',
              warnaTombol: red,
            );
            if (!res.isConfirmed) return;
            await _jalankan(
              () => PengaduanService.dirutTahap1Aksi(
                pengaduanId: p.supabaseId!,
                oleh: oleh,
                keputusan: Keputusan.tolak,
                catatan: res.text,
              ),
              sukses: 'Pengaduan ditolak & diarsipkan.',
            );
          },
        );
      } else if (p.status == PengaduanStatus.menungguDirutTahap2 ||
          p.status == PengaduanStatus.menungguDirutTahap3) {
        panel = _panelDirutTahap2(p, oleh);
      }
    } else if (role == UserRole.sdm) {
      if (p.status == PengaduanStatus.menungguSdm) {
        panel = _panelSdmPutusanSanksi(p, oleh);
      }
    }

    // Fail-safe untuk eksekutor resmi investigasi (Nurkhuliyah, Ghani Rashid, Dodi Sudrajat)
    if (panel == null &&
        p.status == PengaduanStatus.investigasiBerjalan &&
        (widget.user.nik == '1711161' ||
            widget.user.nik == '1711251' ||
            widget.user.nik == '1711571')) {
      final r = widget.user.nik == '1711161'
          ? UserRole.tpdpk
          : UserRole.kadivKategori;
      panel = _panelKirimHasilInvestigasi(p, oleh, r);
    }

    if (panel == null) return const SizedBox.shrink();

    return GlassSurface(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      blurSigma: 12,
      enableBlur: true,
      tintColor: accent,
      borderColor: accent.withValues(alpha: 0.24),
      child: panel,
    );
  }

  /// Buka halaman Terbitkan SK Sanksi dengan data terlapor sudah terisi
  /// otomatis. [SkSanksiService.terbitkan] akan menandai pengaduan ini
  /// selesai, jadi setelah kembali cukup reload detail.
  Future<void> _bukaTerbitkanSk(Pengaduan p) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TerbitkanSkScreen(
          user: widget.user,
          pengaduan: p,
          pengaduanId: p.supabaseId ?? widget.pengaduanId,
        ),
      ),
    );
    if (!mounted) return;
    _reload();
  }

  Widget _panelTerimaTolak({
    required String judul,
    required VoidCallback onTerima,
    required VoidCallback onTolak,
    String? nomorPengaduan,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(judul),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () async {
                          final setuju = await showKonfirmasiDialog(
                            context: context,
                            judul: 'Konfirmasi Keputusan Tolak',
                            pesan:
                                'Apakah Anda yakin ingin MENOLAK pengaduan ${nomorPengaduan != null ? "No. $nomorPengaduan " : ""}ini?',
                            labelKonfirmasi: 'Ya, Tolak',
                            warnaKonfirmasi: red,
                            iconHeader: Icons.cancel_outlined,
                          );
                          if (setuju) onTolak();
                        },
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Tolak'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: red,
                    side: const BorderSide(color: red),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () async {
                          final setuju = await showKonfirmasiDialog(
                            context: context,
                            judul: 'Konfirmasi Keputusan Terima',
                            pesan:
                                'Apakah Anda yakin ingin MENERIMA pengaduan ${nomorPengaduan != null ? "No. $nomorPengaduan " : ""}ini?',
                            labelKonfirmasi: 'Ya, Terima',
                            warnaKonfirmasi: green,
                            iconHeader: Icons.check_circle_outline,
                          );
                          if (setuju) onTerima();
                        },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Terima'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }


  Widget _panelDirutTahap2(Pengaduan p, String oleh) {
    final isTerbukti = p.isTerbukti;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(
          p.dirutMenungguTahap3
              ? 'Persetujuan Direktur Utama (Tahap 3 — Peninjauan Kembali)'
              : 'Persetujuan Direktur Utama (Tahap 2)',
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: (isTerbukti ? red : const Color(0xFF0284C7)).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: (isTerbukti ? red : const Color(0xFF0284C7)).withValues(alpha: 0.3),
            ),
          ),
          child: Text(
            isTerbukti
                ? 'Hasil Investigasi: TERBUKTI.\nBila disetujui, pengaduan akan diteruskan ke Bagian SDM untuk pembuatan Surat Putusan Sanksi resmi.'
                : 'Hasil Investigasi: TIDAK TERBUKTI.\nBila disetujui, pengaduan akan langsung diarsipkan dan nama baik terlapor dipulihkan.',
            style: TextStyle(
              fontSize: 12,
              color: isTerbukti ? red : const Color(0xFF0284C7),
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () async {
                          final res = await _dialogCatatan(
                            judul: 'Catatan Peninjauan Kembali (Tinjau Ulang)',
                            wajib: true,
                            labelTombol: 'Kirim ke KSPI',
                            hint:
                                'Jelaskan poin yang perlu diinvestigasi ulang oleh KSPI/Eksekutor...',
                          );
                          if (!res.isConfirmed) return;
                          if (!mounted) return;
                          final setuju = await showKonfirmasiDialog(
                            context: context,
                            judul: 'Konfirmasi Peninjauan Kembali',
                            pesan:
                                'Apakah Anda yakin ingin mengembalikan pengaduan No. ${p.nomorPengaduan} ini ke KSPI untuk peninjauan kembali?',
                            labelKonfirmasi: 'Ya, Tinjau Kembali',
                            warnaKonfirmasi: const Color(0xFF0284C7),
                            iconHeader: Icons.replay_rounded,
                          );
                          if (!setuju) return;
                          await _jalankan(
                            () => PengaduanService.direksiTahap2PeninjauanKembali(
                              pengaduanId: p.supabaseId!,
                              oleh: oleh,
                              catatan: res.text,
                            ),
                            sukses:
                                'Dikembalikan ke KSPI untuk investigasi ulang.',
                          );
                        },
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('Tinjau Ulang'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0284C7),
                    side: const BorderSide(color: Color(0xFF0284C7)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () async {
                          final setuju = await showKonfirmasiDialog(
                            context: context,
                            judul: 'Konfirmasi Terima Hasil',
                            pesan:
                                'Apakah Anda yakin menerima hasil investigasi pengaduan No. ${p.nomorPengaduan} ini?',
                            labelKonfirmasi: 'Ya, Terima',
                            warnaKonfirmasi: green,
                            iconHeader: Icons.check_circle_outline,
                          );
                          if (!setuju) return;
                          await _jalankan(
                            () => PengaduanService.direksiTahap2Aksi(
                              pengaduanId: p.supabaseId!,
                              oleh: oleh,
                              keputusan: Keputusan.terima,
                              kesimpulanInvestigasi: p.kesimpulanInvestigasi,
                            ),
                            sukses: isTerbukti
                                ? 'Hasil diterima & diteruskan ke SDM.'
                                : 'Hasil diterima & pengaduan diarsipkan.',
                          );
                        },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Terima Hasil'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _panelSdmPutusanSanksi(Pengaduan p, String oleh) {
    const listJenisSanksi = [
      'Teguran Lisan',
      'Teguran Tertulis',
      'Penundaan Kenaikan Gaji Berkala',
      'Penurunan Pangkat / Golongan',
      'Pemotongan Gaji',
      'Pembebasan Dari Jabatan',
      'Pemberhentian Dengan Hormat',
      'Pemberhentian Tidak Dengan Hormat (PHK)',
      'Sanksi Disiplin Lainnya',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Penerbitan Surat Putusan Sanksi SDM'),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: _glassSubDecoration(
            context,
            tint: red,
            borderColor: red.withValues(alpha: 0.24),
            radius: 12,
          ),
          child: const Text(
            'Pengaduan ini telah terbukti bersalah berdasarkan investigasi dan disetujui Direktur Utama. Bagian SDM berwenang menetapkan Surat Putusan Sanksi resmi.',
            style: TextStyle(
              fontSize: 11.5,
              color: red,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text('Nomor Surat Putusan Sanksi *',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: labelDark)),
        const SizedBox(height: 6),
        TextField(
          controller: _nomorSuratController,
          decoration: _glassInputDecoration(
            context,
            hintText: 'Contoh: SP/SDM/2026/014',
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 14),
        Text('Jenis Sanksi yang Dikenakan *',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: labelDark)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _selectedJenisSanksi,
          items: listJenisSanksi
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedJenisSanksi = val);
          },
          decoration: _glassInputDecoration(
            context,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 14),
        Text('Catatan / Diktum Putusan (Opsional)',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: labelDark)),
        const SizedBox(height: 6),
        TextField(
          controller: _catatanSdmController,
          maxLines: 3,
          decoration: _glassInputDecoration(
            context,
            hintText: 'Uraikan isi sanksi atau dasar pertimbangan putusan...',
          ),
        ),
        const SizedBox(height: 14),
        Text('Unggah Dokumen Surat Putusan (PDF / Scan)',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: labelDark)),
        const SizedBox(height: 6),
        MediaLampiranPicker(
          controller: _putusanMedia,
          prefix: 'putusan_${p.nomorPengaduan}',
          includeFoto: true,
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: _isProcessing
                ? null
                : () async {
                    final nomor = _nomorSuratController.text.trim();
                    if (nomor.isEmpty) {
                      _showSnack('Nomor Surat Putusan wajib diisi.', red);
                      return;
                    }
                    final setuju = await showKonfirmasiDialog(
                      context: context,
                      judul: 'Konfirmasi Putusan Sanksi',
                      pesan:
                          'Apakah Anda yakin menetapkan sanksi ($_selectedJenisSanksi) dengan nomor surat $nomor dan menyelesaikan pengaduan No. ${p.nomorPengaduan}?',
                      labelKonfirmasi: 'Ya, Tetapkan',
                      warnaKonfirmasi: green,
                      iconHeader: Icons.assignment_turned_in_rounded,
                    );
                    if (!setuju) return;
                    final file = _putusanMedia.dokumen.isNotEmpty
                        ? _putusanMedia.dokumen.first
                        : (_putusanMedia.foto.isNotEmpty
                            ? _putusanMedia.foto.first
                            : '');
                    await _jalankan(
                      () => PengaduanService.sdmPutusanSanksi(
                        pengaduanId: p.supabaseId ?? widget.pengaduanId,
                        oleh: oleh,
                        nomorSuratPutusan: nomor,
                        jenisSanksi: _selectedJenisSanksi,
                        fileSuratPutusan: file,
                        catatan: _catatanSdmController.text.trim().isEmpty
                            ? null
                            : _catatanSdmController.text.trim(),
                      ),
                      sukses:
                          'Surat Putusan Sanksi berhasil diterbitkan. Pengaduan selesai.',
                    );
                  },
            icon: const Icon(Icons.assignment_turned_in_rounded, size: 18),
            label: const Text('Tetapkan Sanksi & Selesaikan Pengaduan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 42,
          child: OutlinedButton.icon(
            onPressed: _isProcessing ? null : () => _bukaTerbitkanSk(p),
            icon: const Icon(Icons.description_outlined, size: 16),
            label: const Text('Buka Form SK Sanksi Lengkap (Opsi Lanjutan)'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0284C7),
              side: const BorderSide(color: Color(0xFF0284C7)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _panelKspiPilihEksekutor(Pengaduan p, String oleh) {
    final listOfficial = [
      {
        'nik': '1711571',
        'nama': 'Ghani Rashid',
        'jabatan': 'Kepala Divisi SPI (Administrasi & Keuangan)',
        'category': 'kadiv',
        'divisi': 'Administrasi',
      },
      {
        'nik': '1711251',
        'nama': 'Nurkhuliyah',
        'jabatan': 'Kepala Divisi SPI (Teknik)',
        'category': 'kadiv',
        'divisi': 'Teknik',
      },
      {
        'nik': '1711161',
        'nama': 'Dodi Sudrajat',
        'jabatan': 'TPDPK / Anggota Tim SPI',
        'category': 'tpdpk',
        'divisi': null,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Pilih Tim Eksekutor Investigasi'),
        const SizedBox(height: 6),
        Text(
          'Direktur Utama telah menyetujui investigasi. Pilih salah satu eksekutor investigasi di bawah:',
          style: TextStyle(fontSize: 11.5, color: hintGrey, height: 1.4),
        ),
        const SizedBox(height: 12),
        for (final item in listOfficial) ...[
          GlassSurface(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            borderRadius: 14,
            blurSigma: 8,
            tintColor: const Color(0xFF0284C7),
            borderColor: const Color(0xFF0284C7).withValues(alpha: 0.25),
            child: ListTile(
              leading: const GlassIconBox(
                icon: Icons.person_rounded,
                color: Color(0xFF0284C7),
                size: 40,
                iconSize: 20,
                borderRadius: 12,
              ),
              title: Text(
                item['nama']!,
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: labelDark),
              ),
              subtitle: Text(
                '${item['jabatan']} • NIK ${item['nik']}',
                style: TextStyle(fontSize: 11, color: hintGrey),
              ),
              trailing: ElevatedButton(
                onPressed: _isProcessing
                    ? null
                    : () async {
                        final catatan = await _dialogCatatan(
                          judul: 'Catatan Penugasan Investigasi (Opsional)',
                          hint: 'Instruksi khusus kepada ${item['nama']}...',
                        );
                        if (!catatan.isConfirmed || !mounted) return;
                        final setuju = await showKonfirmasiDialog(
                          context: context,
                          judul: 'Konfirmasi Penugasan Eksekutor',
                          pesan:
                              'Apakah Anda yakin ingin menugaskan ${item['nama']} sebagai eksekutor investigasi pengaduan No. ${p.nomorPengaduan}?',
                          labelKonfirmasi: 'Ya, Tugaskan',
                          warnaKonfirmasi: const Color(0xFF0284C7),
                          iconHeader: Icons.person_add_alt_1_rounded,
                        );
                        if (!setuju) return;
                        await _jalankan(
                          () => PengaduanService.reviewDanPilihEksekutor(
                            pengaduanId: p.supabaseId!,
                            oleh: oleh,
                            selectedExecutors: [
                              PegawaiOption(
                                id: item['nik']!,
                                name: item['nama']!,
                                nik: item['nik']!,
                                jabatan: item['jabatan']!,
                                unitKerja: 'SPI',
                                role: item['category']!,
                                divisiKadiv: item['divisi'],
                              ),
                            ],
                            eksekutorCategory: item['category'],
                            divisiKadiv: item['divisi'],
                            catatan: catatan.text,
                          ),
                          sukses:
                              'Eksekutor ${item['nama']} berhasil ditugaskan.',
                        );
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text('Tugaskan', style: TextStyle(fontSize: 12)),
              ),
            ),
          ),
        ],
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton.icon(
            onPressed: _isProcessing
                ? null
                : () async {
                    final picked = await showPegawaiPickerSheet(
                      context: context,
                      title: 'Pilih Eksekutor Investigasi',
                      onlyExecutors: true,
                    );
                    if (picked == null) return;
                    final catatan = await _dialogCatatan(
                      judul: 'Catatan Penugasan Investigasi (Opsional)',
                      hint: 'Instruksi khusus kepada ${picked.name}...',
                    );
                    if (!catatan.isConfirmed || !mounted) return;
                    final setuju = await showKonfirmasiDialog(
                      context: context,
                      judul: 'Konfirmasi Penugasan Eksekutor',
                      pesan:
                          'Apakah Anda yakin ingin menugaskan ${picked.name} sebagai eksekutor investigasi pengaduan No. ${p.nomorPengaduan}?',
                      labelKonfirmasi: 'Ya, Tugaskan',
                      warnaKonfirmasi: const Color(0xFF0284C7),
                      iconHeader: Icons.person_add_alt_1_rounded,
                    );
                    if (!setuju) return;
                    await _jalankan(
                      () => PengaduanService.reviewDanPilihEksekutor(
                        pengaduanId: p.supabaseId!,
                        oleh: oleh,
                        selectedExecutors: [picked],
                        eksekutorCategory: picked.role,
                        divisiKadiv: picked.divisiKadiv,
                        catatan: catatan.text,
                      ),
                      sukses: 'Eksekutor ${picked.name} berhasil ditugaskan.',
                    );
                  },
            icon: const Icon(Icons.people_outline_rounded, size: 18),
            label: const Text('Pilih dari Daftar Pegawai Lainnya'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0284C7),
              side: const BorderSide(color: Color(0xFF0284C7)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _panelKirimHasilInvestigasi(Pengaduan p, String oleh, UserRole role) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Kirim Hasil Investigasi'),
        const SizedBox(height: 6),
        Text(
          'Tentukan kesimpulan pemeriksaan, uraikan temuan fakta lapangan, buat surat rekomendasi, serta lampirkan bukti investigasi. Berkas langsung masuk ke Direktur Utama.',
          style: TextStyle(fontSize: 11.5, color: hintGrey, height: 1.4),
        ),
        const SizedBox(height: 14),
        Text('Kesimpulan Investigasi *',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: labelDark)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () {
                  setState(() {
                    _kesimpulanInvestigasi = 'terbukti';
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                  decoration: _glassSubDecoration(
                    context,
                    tint: _kesimpulanInvestigasi == 'terbukti' ? red : null,
                    borderColor:
                        _kesimpulanInvestigasi == 'terbukti' ? red : null,
                    radius: 12,
                    borderWidth:
                        _kesimpulanInvestigasi == 'terbukti' ? 1.8 : 1.0,
                  ),
                  child: Center(
                    child: Text(
                      'Terbukti',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _kesimpulanInvestigasi == 'terbukti'
                            ? red
                            : labelDark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                onTap: () {
                  setState(() {
                    _kesimpulanInvestigasi = 'tidak_terbukti';
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                  decoration: _glassSubDecoration(
                    context,
                    tint: _kesimpulanInvestigasi == 'tidak_terbukti'
                        ? const Color(0xFF0284C7)
                        : null,
                    borderColor: _kesimpulanInvestigasi == 'tidak_terbukti'
                        ? const Color(0xFF0284C7)
                        : null,
                    radius: 12,
                    borderWidth:
                        _kesimpulanInvestigasi == 'tidak_terbukti' ? 1.8 : 1.0,
                  ),
                  child: Center(
                    child: Text(
                      'Tidak Terbukti',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _kesimpulanInvestigasi == 'tidak_terbukti'
                            ? const Color(0xFF0284C7)
                            : labelDark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text('Temuan / Fakta Investigasi *',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: labelDark)),
        const SizedBox(height: 6),
        TextField(
          controller: _hasilController,
          maxLines: 3,
          decoration: _glassInputDecoration(
            context,
            hintText: 'Uraikan hasil investigasi dan temuan fakta di lapangan...',
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Surat Rekomendasi *',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: labelDark)),
            TextButton.icon(
              onPressed: () => setState(() => _isiTemplateRekomendasi(p)),
              icon: const Icon(Icons.description_outlined, size: 15),
              label: const Text('Gunakan Template',
                  style:
                      TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF0284C7),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _rekomendasiController,
          maxLines: 4,
          decoration: _glassInputDecoration(
            context,
            hintText:
                'Ketik surat rekomendasi atau gunakan tombol template di atas...',
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Unggah Bukti Investigasi (Foto / Dokumen) *',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: labelDark)),
            if (_investigasiMedia.foto.isNotEmpty ||
                _investigasiMedia.dokumen.isNotEmpty)
              Text(
                '${_investigasiMedia.foto.length} Foto, ${_investigasiMedia.dokumen.length} Dokumen',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF27AE60),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (_investigasiMedia.foto.isEmpty &&
            _investigasiMedia.dokumen.isEmpty &&
            _investigasiMedia.isEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: _glassSubDecoration(
              context,
              tint: const Color(0xFFE74C3C),
              borderColor: const Color(0xFFE74C3C).withValues(alpha: 0.4),
              radius: 10,
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFE74C3C), size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pemberitahuan: Foto bukti investigasi belum diinput. Harap lampirkan bukti foto temuan atau dokumen hasil investigasi sebelum dikirim ke Dirut.',
                    style: TextStyle(
                      color: Color(0xFFE74C3C),
                      fontSize: 11.5,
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
          controller: _investigasiMedia,
          prefix: 'inv_${p.nomorPengaduan}',
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: _isProcessing
                ? null
                : () async {
                    final hasil = _hasilController.text.trim();
                    final rekomendasi = _rekomendasiController.text.trim();
                    if (hasil.isEmpty || rekomendasi.isEmpty) {
                      _showSnack(
                          'Hasil investigasi & surat rekomendasi wajib diisi.',
                          red);
                      return;
                    }
                    if (_investigasiMedia.foto.isEmpty &&
                        _investigasiMedia.dokumen.isEmpty &&
                        _investigasiMedia.isEmpty) {
                      _showSnack(
                          'Foto bukti investigasi belum diinput! Harap lampirkan bukti foto atau dokumen hasil investigasi.',
                          red);
                      return;
                    }
                    final setuju = await showKonfirmasiDialog(
                      context: context,
                      judul: 'Konfirmasi Kirim Hasil Investigasi',
                      pesan:
                          'Apakah Anda yakin ingin mengirim hasil investigasi (Kesimpulan: ${_kesimpulanInvestigasi == "terbukti" ? "TERBUKTI" : "TIDAK TERBUKTI"}) pengaduan No. ${p.nomorPengaduan} ini ke Direktur Utama?',
                      labelKonfirmasi: 'Ya, Kirim ke Dirut',
                      warnaKonfirmasi: const Color(0xFF0284C7),
                      iconHeader: Icons.send_rounded,
                    );
                    if (!setuju) return;
                    await _jalankan(
                      () => PengaduanService.kirimHasilInvestigasi(
                        pengaduanId: p.supabaseId!,
                        oleh: oleh,
                        role: role,
                        hasil: hasil,
                        rekomendasi: rekomendasi,
                        kesimpulanInvestigasi: _kesimpulanInvestigasi,
                        foto: _investigasiMedia.foto,
                        video: _investigasiMedia.video,
                        voice: _investigasiMedia.voice,
                        dokumen: _investigasiMedia.dokumen,
                      ),
                      sukses:
                          'Hasil investigasi dikirim langsung ke Direktur Utama.',
                    );
                  },
            icon: const Icon(Icons.send_rounded, size: 18),
            label: const Text('Kirim Hasil Investigasi ke Dirut'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0284C7),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _panelVerifikasiKadiv(Pengaduan p, String oleh) {
    String kategoriPilihan = p.kategori;
    const opsiKategori = ['Pelanggaran Administrasi', 'Pelanggaran Teknik'];
    final divisiSaya = widget.user.divisiKadiv;
    return StatefulBuilder(
      builder: (_, setLocal) {
        // Divisi Kadiv yang berwenang atas kategori yang sedang dipilih.
        final divisiKategori = divisiKadivDariKategori(kategoriPilihan);
        // True bila Kadiv mengubah jenis pelanggaran menjadi milik divisi
        // lain -> pengaduan harus DILEMPAR ke Kadiv divisi tsb, bukan
        // diteruskan ke KSPI oleh Kadiv yang sekarang.
        final pindahDivisi = divisiSaya != null &&
            divisiKategori != null &&
            divisiKategori != divisiSaya;

        Future<void> proses(Keputusan keputusan) async {
          final isTerima = keputusan == Keputusan.terima;
          final setuju = await showKonfirmasiDialog(
            context: context,
            judul: 'Konfirmasi Keputusan ${keputusan.label}',
            pesan:
                'Apakah Anda yakin ingin ${isTerima ? "MENERIMA" : "MENOLAK"} pengaduan No. ${p.nomorPengaduan} ini?',
            labelKonfirmasi: 'Ya, ${keputusan.label}',
            warnaKonfirmasi: isTerima ? green : red,
            iconHeader: isTerima ? Icons.check_circle_outline : Icons.cancel_outlined,
          );
          if (!setuju) return;

          String? catatan;
          if (keputusan == Keputusan.tolak) {
            final res = await _dialogCatatan(
              judul: 'Catatan Penolakan (opsional)',
            );
            if (!res.isConfirmed) return;
            catatan = res.text;
          }
          final kategoriBaru =
              kategoriPilihan != p.kategori ? kategoriPilihan : null;
          await _jalankan(
            () => PengaduanService.kadivAksi(
              pengaduanId: p.supabaseId!,
              oleh: oleh,
              keputusan: keputusan,
              catatan: catatan,
              kategoriBaru: kategoriBaru,
            ),
            sukses: 'Terverifikasi & diteruskan ke KSPI.',
          );
        }

        Future<void> alihkan() async {
          final setuju = await showKonfirmasiDialog(
            context: context,
            judul: 'Konfirmasi Pengalihan',
            pesan:
                'Apakah Anda yakin ingin MENGALIHKAN pengaduan No. ${p.nomorPengaduan} ini ke ${divisiKategori?.label ?? "divisi lain"}?',
            labelKonfirmasi: 'Ya, Alihkan',
            warnaKonfirmasi: const Color(0xFFE67E22),
            iconHeader: Icons.swap_horiz_rounded,
          );
          if (!setuju) return;

          final res = await _dialogCatatan(
            judul: 'Alasan Pengalihan (Wajib)',
            hint:
                'Jelaskan alasan pengalihan ke ${divisiKategori?.label ?? "divisi lain"}...',
            wajib: true,
            labelTombol: 'Alihkan',
            warnaTombol: const Color(0xFFE67E22),
          );
          if (!res.isConfirmed) return;
          await _jalankan(
            () => PengaduanService.alihkanKategoriKadiv(
              pengaduanId: p.supabaseId!,
              oleh: oleh,
              kategoriBaru: kategoriPilihan,
              nomorPengaduan: p.nomorPengaduan,
              catatan: res.text,
            ),
            sukses: 'Pengaduan dialihkan ke ${divisiKategori!.label}.',
          );
          if (mounted) Navigator.of(context).maybePop();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('Verifikasi Pengaduan'),
            const SizedBox(height: 6),
            Text(
              'Perbaiki jenis pelanggaran bila pegawai salah menempatkannya. '
              'Bila jenisnya menjadi kewenangan divisi lain, pengaduan '
              'otomatis dialihkan ke Kadiv divisi tersebut. Selama jenisnya '
              'tetap di divisi Anda, Terima maupun Tolak sama-sama '
              'diteruskan ke KSPI (keputusan tetap dicatat).',
              style: TextStyle(fontSize: 11.5, color: hintGrey, height: 1.4),
            ),
            const SizedBox(height: 12),
            Text('Kategori Pelanggaran',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: labelDark)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final k in opsiKategori)
                  ChoiceChip(
                    label: Text(k, style: const TextStyle(fontSize: 11.5)),
                    selected: kategoriPilihan == k,
                    selectedColor: accent,
                    labelStyle: TextStyle(
                      color: kategoriPilihan == k ? Colors.white : labelDark,
                    ),
                    onSelected: (_) => setLocal(() => kategoriPilihan = k),
                  ),
              ],
            ),
            if (pindahDivisi) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE67E22).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: const Color(0xFFE67E22).withValues(alpha: 0.35)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.swap_horiz_rounded,
                        size: 18, color: Color(0xFFE67E22)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Jenis pelanggaran ini bukan kewenangan '
                        '${divisiSaya.label}. Pengaduan akan dialihkan ke '
                        '${divisiKategori.label} dan hilang dari kotak masuk '
                        'Anda.',
                        style: TextStyle(
                            fontSize: 11.5, color: labelDark, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : alihkan,
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: Text('Alihkan ke ${divisiKategori.label}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE67E22),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _isProcessing
                            ? null
                            : () => proses(Keputusan.tolak),
                        icon: const Icon(Icons.close_rounded, size: 18),
                        label: const Text('Tolak'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: red,
                          side: const BorderSide(color: red),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing
                            ? null
                            : () => proses(Keputusan.terima),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text('Terima'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _panelTeruskanKeDirut(Pengaduan p, String oleh) {
    final keputusanKadivLabel = p.keputusanKadiv?.label ?? '-';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Review & Verifikasi KSPI'),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: _glassSubDecoration(
            context,
            tint: p.keputusanKadiv == Keputusan.tolak ? red : green,
            radius: 12,
          ),
          child: Row(
            children: [
              Icon(
                p.keputusanKadiv == Keputusan.tolak
                    ? Icons.close_rounded
                    : Icons.check_rounded,
                size: 16,
                color: p.keputusanKadiv == Keputusan.tolak ? red : green,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Keputusan Kadiv: $keputusanKadivLabel'
                  '${p.catatanKadiv != null && p.catatanKadiv!.trim().isNotEmpty ? ' — ${p.catatanKadiv}' : ''}',
                  style:
                      TextStyle(fontSize: 11.5, color: labelDark, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Tinjau & verifikasi kembali laporan ini sebelum diteruskan ke '
          'Dirut. KSPI dapat menolak pengaduan di tahap ini — bila ditolak, '
          'proses berhenti, pengaduan diarsipkan, dan alasannya '
          'disampaikan ke pelapor.',
          style: TextStyle(fontSize: 11.5, color: hintGrey, height: 1.4),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () async {
                          final setuju = await showKonfirmasiDialog(
                            context: context,
                            judul: 'Konfirmasi Keputusan Tolak',
                            pesan:
                                'Apakah Anda yakin ingin MENOLAK & MENGARSIPKAN pengaduan No. ${p.nomorPengaduan} ini?',
                            labelKonfirmasi: 'Ya, Tolak',
                            warnaKonfirmasi: red,
                            iconHeader: Icons.cancel_outlined,
                          );
                          if (!setuju) return;

                          final res = await _dialogCatatan(
                            judul: 'Alasan Penolakan KSPI',
                            hint: 'Jelaskan alasan pengaduan ini ditolak...',
                            wajib: true,
                            labelTombol: 'Tolak & Arsipkan',
                            warnaTombol: red,
                          );
                          if (!res.isConfirmed) return;
                          await _jalankan(
                            () => PengaduanService.kspiTolak(
                              pengaduanId: p.supabaseId!,
                              oleh: oleh,
                              catatan: res.text!,
                            ),
                            sukses:
                                'Pengaduan ditolak KSPI & diarsipkan. Pelapor telah diberi tahu.',
                          );
                        },
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Tolak'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: red,
                    side: const BorderSide(color: red),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () async {
                          final setuju = await showKonfirmasiDialog(
                            context: context,
                            judul: 'Konfirmasi Teruskan ke Dirut',
                            pesan:
                                'Apakah Anda yakin ingin MENERUSKAN pengaduan No. ${p.nomorPengaduan} ini ke Dirut?',
                            labelKonfirmasi: 'Ya, Teruskan',
                            warnaKonfirmasi: accent,
                            iconHeader: Icons.forward_to_inbox_rounded,
                          );
                          if (!setuju) return;

                          await _jalankan(
                            () => PengaduanService.kspiTeruskanKeDirut(
                              pengaduanId: p.supabaseId!,
                              oleh: oleh,
                            ),
                            sukses: 'Pengaduan diteruskan ke Dirut.',
                          );
                        },
                  icon: const Icon(Icons.forward_to_inbox_rounded, size: 18),
                  label: const Text('Teruskan ke Dirut'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _panelSelesaikanTindakLanjut(Pengaduan p, String oleh, UserRole role) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Tindak Lanjut'),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: _isProcessing
                ? null
                : () async {
                    final setuju = await showKonfirmasiDialog(
                      context: context,
                      judul: 'Konfirmasi Tindak Lanjut Selesai',
                      pesan:
                          'Apakah Anda yakin ingin MENANDAI tindak lanjut pengaduan No. ${p.nomorPengaduan} ini SELESAI?',
                      labelKonfirmasi: 'Ya, Selesaikan',
                      warnaKonfirmasi: green,
                      iconHeader: Icons.flag_rounded,
                    );
                    if (!setuju) return;

                    final res = await _dialogCatatan(
                      judul: 'Catatan Tindak Lanjut',
                      hint: 'Jelaskan tindak lanjut yang sudah dijalankan...',
                    );
                    if (!res.isConfirmed) return;
                    await _jalankan(
                      () => PengaduanService.selesaikanTindakLanjut(
                        pengaduanId: p.supabaseId!,
                        oleh: oleh,
                        role: role,
                        catatan: res.text,
                      ),
                      sukses: 'Tindak lanjut selesai, diteruskan ke SDM.',
                    );
                  },
            icon: const Icon(Icons.flag_rounded, size: 18),
            label: const Text('Tandai Tindak Lanjut Selesai'),
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    );
  }
}