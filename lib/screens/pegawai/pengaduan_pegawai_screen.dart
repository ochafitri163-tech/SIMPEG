import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/pengaduan_service.dart';
import '../../models/task_model.dart';
import '../../models/user_role.dart';
import '../../widgets/media_lampiran_picker.dart';
import '../../widgets/pegawai_picker_sheet.dart';
import '../../widgets/konfirmasi_dialog.dart';
import 'status_pengaduan_screen.dart';
import '../../theme/app_colors.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';

/// Halaman "Pengaduan Pegawai" — form untuk mengirimkan keluhan/pengaduan
/// pegawai. Setelah dikirim, pengaduan disimpan lewat [PengaduanService].
class PengaduanPegawaiScreen extends StatefulWidget {
  final AppUser user;
  const PengaduanPegawaiScreen({super.key, required this.user});

  @override
  State<PengaduanPegawaiScreen> createState() => _PengaduanPegawaiScreenState();
}

class _PengaduanPegawaiScreenState extends State<PengaduanPegawaiScreen> {
  static const Color navy = Color(0xFF0D2C6E);
  static const Color accent = Color(0xFF2E86AB);
  static const Color red = Color(0xFFE74C3C);
  Color get labelDark => AppColors.textPrimary(context);
  Color get hintGrey => AppColors.textSecondary(context);

  static const List<String> _kategoriOptions = [
    'Pelanggaran Administrasi',
    'Pelanggaran Teknik',
  ];

  static const int _minDeskripsiLength = 30;

  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();

  String? _kategori;
  PegawaiOption? _selectedPelaku;
  final List<_FotoLampiran> _fotoLampiran = [];
  final ImagePicker _picker = ImagePicker();
  final MediaLampiranController _mediaController = MediaLampiranController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _deskripsiController.addListener(_onDeskripsiChanged);
  }

  void _onDeskripsiChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _pilihPelaku() async {
    final picked = await showPegawaiTersangkaPickerSheet(
      context: context,
      selectedPegawai: _selectedPelaku,
      currentUserNik: widget.user.nik,
      title: 'Pilih Pegawai yang Diadukan',
    );
    if (picked == null) return;
    setState(() {
      _selectedPelaku = picked;
    });
  }

  @override
  void dispose() {
    _deskripsiController.removeListener(_onDeskripsiChanged);
    _judulController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _pilihKategori() async {
    final selected = await showGlassModalBottomSheet<String>(
      context: context,
      builder: (ctx) {
        return GlassBottomSheetSurface(
          maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GlassSheetDragHandle(margin: EdgeInsets.only(bottom: 16)),
              GlassSheetHeader(
                icon: Icons.category_rounded,
                title: 'Pilih Kategori',
                subtitle: 'Pilih jenis kategori pengaduan',
                accentColor: accent,
                onClose: () => Navigator.pop(ctx),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < _kategoriOptions.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _buildKategoriOptionCard(ctx, _kategoriOptions[i]),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (selected == null) return;
    setState(() => _kategori = selected);
  }

  Widget _buildKategoriOptionCard(BuildContext sheetContext, String kategori) {
    final isSelected = _kategori == kategori;
    final iconData = kategori == 'Pelanggaran Administrasi'
        ? Icons.admin_panel_settings_rounded
        : Icons.engineering_rounded;

    return GlassOptionCard(
      isSelected: isSelected,
      accentColor: accent,
      onTap: () => Navigator.pop(sheetContext, kategori),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: isSelected ? accent : navy.withValues(alpha: 0.85),
            child: Icon(
              iconData,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              kategori,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: labelDark,
              ),
            ),
          ),
          if (isSelected)
            const Icon(
              Icons.check_circle_rounded,
              color: accent,
              size: 24,
            ),
        ],
      ),
    );
  }

  Future<void> _pilihSumberFoto() async {
    final source = await showGlassModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) {
        return GlassBottomSheetSurface(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GlassSheetDragHandle(margin: EdgeInsets.only(bottom: 8)),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined, color: accent),
                title: Text('Ambil foto dengan kamera',
                    style: TextStyle(fontSize: 13.5, color: labelDark)),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading:
                    const Icon(Icons.photo_library_outlined, color: accent),
                title: Text('Pilih dari galeri',
                    style: TextStyle(fontSize: 13.5, color: labelDark)),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        );
      },
    );
    if (source == null) return;

    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() => _fotoLampiran.add(_FotoLampiran(picked, bytes)));
      _showSnack('Foto berhasil dilampirkan.', accent);
    } catch (e) {
      _showSnack('Gagal mengambil foto: $e', red);
    }
  }

  void _hapusFoto(int index) {
    setState(() => _fotoLampiran.removeAt(index));
  }

  /// Encode semua foto lampiran ke data URI dan kembalikan daftarnya.
  Future<List<String>> _uploadFotoLampiran() async {
    final urls = <String>[];
    for (int i = 0; i < _fotoLampiran.length; i++) {
      final foto = _fotoLampiran[i];
      if (foto.bytes.isNotEmpty) {
        urls.add('data:image/jpeg;base64,${base64Encode(foto.bytes)}');
      }
    }
    return urls;
  }

  Future<void> _kirimPengaduan() async {
    if (_selectedPelaku == null) {
      _showSnack('Silakan pilih pegawai yang diadukan dari data.', red);
      return;
    }
    if (_kategori == null) {
      _showSnack('Silakan pilih kategori pengaduan.', red);
      return;
    }
    if (_judulController.text.trim().isEmpty) {
      _showSnack('Judul singkat tidak boleh kosong.', red);
      return;
    }
    final deskripsiTrim = _deskripsiController.text.trim();
    if (deskripsiTrim.isEmpty) {
      _showSnack('Deskripsi tidak boleh kosong.', red);
      return;
    }
    if (deskripsiTrim.length < _minDeskripsiLength) {
      _showSnack(
        'Deskripsi pengaduan minimal $_minDeskripsiLength karakter agar informasi lebih detail dan jelas (saat ini baru ${deskripsiTrim.length} karakter).',
        red,
      );
      return;
    }

    final setuju = await showKonfirmasiDialog(
      context: context,
      judul: 'Konfirmasi Kirim Pengaduan',
      pesan:
          'Apakah Anda yakin ingin mengirim pengaduan ini terhadap ${_selectedPelaku!.name} (${_kategori!})?',
      labelKonfirmasi: 'Ya, Kirim',
      warnaKonfirmasi: red,
      iconHeader: Icons.send_rounded,
    );
    if (!setuju || !mounted) return;

    setState(() => _isSubmitting = true);

    try {
      final fotoUrls =
          _fotoLampiran.isNotEmpty ? await _uploadFotoLampiran() : <String>[];

      await PengaduanService.submit(
        user: widget.user,
        kategori: _kategori!,
        judul: _judulController.text.trim(),
        pihakTerlapor: _selectedPelaku!.name,
        nikPelaku: _selectedPelaku!.nik,
        jabatanPelaku: _selectedPelaku!.jabatan,
        deskripsi: _deskripsiController.text.trim(),
        fotoBukti: [...fotoUrls, ..._mediaController.foto],
        videoBukti: _mediaController.video,
        voiceNote: _mediaController.voice,
        dokumenPendukung: _mediaController.dokumen,
        anonim: false,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showSnack('Pengaduan berhasil dikirim.', const Color(0xFF27AE60));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showSnack('Gagal mengirim pengaduan: $e', red);
    }
  }

  void _showSnack(String message, Color color) {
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

  @override
  Widget build(BuildContext context) {
    return FeatureScaffold(
      title: 'Pengaduan Pegawai',
      subtitle: 'Sampaikan laporan atau keluhan kedinasan',
      icon: Icons.chat_bubble_rounded,
      trailing: Tooltip(
        message: 'Riwayat Pengaduan',
        child: Material(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => StatusPengaduanScreen(
                    user: widget.user, showBackButton: true),
              ),
            ),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.24),
                ),
              ),
              child: const Icon(
                Icons.history_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildFieldLabel('Pelaku / Pihak yang Diadukan'),
                  const SizedBox(height: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _pilihPelaku,
                    child: GlassSurface(
                      width: double.infinity,
                      borderRadius: 16,
                      tintColor: accent,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          const GlassIconBox(
                            icon: Icons.person_search_rounded,
                            color: accent,
                            size: 40,
                            iconSize: 20,
                            borderRadius: 12,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedPelaku != null
                                      ? _selectedPelaku!.name
                                      : 'Pilih Pegawai dari Data',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: _selectedPelaku != null
                                        ? labelDark
                                        : accent,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _selectedPelaku != null
                                      ? '${_selectedPelaku!.jabatan} · NIK: ${_selectedPelaku!.nik}'
                                      : 'Klik di sini untuk memilih pegawai dari data',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: hintGrey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            _selectedPelaku != null
                                ? Icons.swap_horiz_rounded
                                : Icons.chevron_right_rounded,
                            color: accent,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_selectedPelaku != null)
                    GlassSurface(
                      width: double.infinity,
                      borderRadius: 16,
                      tintColor: const Color(0xFF16A34A),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.verified_user_rounded,
                                  size: 15, color: Color(0xFF16A34A)),
                              SizedBox(width: 6),
                              Text(
                                'Pegawai yang Diadukan',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF16A34A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _selectedPelaku!.name,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: labelDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _selectedPelaku!.jabatan,
                            style: TextStyle(fontSize: 12.5, color: hintGrey),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'NIK: ${_selectedPelaku!.nik}  ·  ${_selectedPelaku!.unitKerja}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: hintGrey.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  _buildFieldLabel('Kategori'),
                  const SizedBox(height: 8),
                  _buildKategoriField(),
                  const SizedBox(height: 18),
                  _buildFieldLabel('Judul Singkat'),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _judulController,
                    hint: 'Contoh: AC ruangan rusak',
                  ),
                  const SizedBox(height: 18),
                  GlassTrailingRow(
                    gap: 8,
                    maxTrailingFraction: 0.55,
                    leading: _buildFieldLabel('Deskripsi'),
                    trailing: StatusBadge(
                      label: 'Min. $_minDeskripsiLength Karakter',
                      color: _deskripsiController.text.trim().length >=
                              _minDeskripsiLength
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFD97706),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _deskripsiController,
                    hint:
                        'Jelaskan detail kejadian, kronologi, lokasi, bukti, atau dampak yang dialami (minimal $_minDeskripsiLength karakter)....',
                    maxLines: 5,
                  ),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final currentLen =
                          _deskripsiController.text.trim().length;
                      final isSufficient = currentLen >= _minDeskripsiLength;
                      final progress =
                          (currentLen / _minDeskripsiLength).clamp(0.0, 1.0);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 5,
                              backgroundColor: isSufficient
                                  ? const Color(0xFF16A34A)
                                      .withValues(alpha: 0.20)
                                  : AppColors.divider(context),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isSufficient
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFFD97706),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Icon(
                                      isSufficient
                                          ? Icons.check_circle_rounded
                                          : Icons.info_outline_rounded,
                                      size: 14,
                                      color: isSufficient
                                          ? const Color(0xFF16A34A)
                                          : const Color(0xFFD97706),
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        isSufficient
                                            ? 'Deskripsi memenuhi syarat minimal'
                                            : currentLen == 0
                                                ? 'Wajib minimal $_minDeskripsiLength karakter agar detail jelas'
                                                : 'Kurang ${_minDeskripsiLength - currentLen} karakter lagi',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: isSufficient
                                              ? const Color(0xFF16A34A)
                                              : const Color(0xFFD97706),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '$currentLen/$_minDeskripsiLength',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isSufficient
                                      ? const Color(0xFF16A34A)
                                      : hintGrey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildLampirkanFotoButton(),
                  const SizedBox(height: 16),
                  _buildFieldLabel(
                      'Lampiran Lain (Video, Voice Note, Dokumen)'),
                  const SizedBox(height: 8),
                  MediaLampiranPicker(
                    controller: _mediaController,
                    prefix: widget.user.nik,
                    includeFoto: false,
                  ),
                  const SizedBox(height: 24),
                  _buildKirimButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.bold,
        color: labelDark,
      ),
    );
  }

  Widget _buildKategoriField() {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: _pilihKategori,
      child: GlassSurface(
        width: double.infinity,
        borderRadius: 14,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _kategori ?? 'Pilih kategori pengaduan',
                style: TextStyle(
                  fontSize: 13.5,
                  color: _kategori != null ? labelDark : hintGrey,
                  fontWeight:
                      _kategori != null ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded, color: hintGrey, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return GlassSurface(
      width: double.infinity,
      borderRadius: 14,
      padding: EdgeInsets.zero,
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        style: TextStyle(fontSize: 13.5, color: labelDark),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(fontSize: 13, color: hintGrey),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: accent, width: 1.3),
          ),
        ),
      ),
    );
  }

  Widget _buildLampirkanFotoButton() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_fotoLampiran.isNotEmpty) ...[
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (int i = 0; i < _fotoLampiran.length; i++)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        _fotoLampiran[i].bytes,
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 84,
                            height: 84,
                            color: AppColors.card(context),
                            alignment: Alignment.center,
                            child: Icon(Icons.broken_image_outlined,
                                color: hintGrey, size: 22),
                          );
                        },
                      ),
                    ),
                    Positioned(
                      top: -6,
                      right: -6,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _hapusFoto(i),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: red,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded,
                              color: Colors.white, size: 14),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _pilihSumberFoto,
          child: CustomPaint(
            painter:
                _DashedBorderPainter(color: accent.withValues(alpha: 0.48)),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.white.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_photo_alternate_outlined,
                      size: 18, color: accent),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _fotoLampiran.isEmpty
                          ? 'Lampirkan foto (opsional)'
                          : 'Tambah foto lainnya',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKirimButton() {
    return GlassPrimaryButton(
      label: 'Kirim Pengaduan',
      icon: Icons.send_rounded,
      isLoading: _isSubmitting,
      startColor: const Color(0xFFE11D48),
      endColor: red,
      onPressed: _kirimPengaduan,
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;

  static const double _radius = 12;
  static const double _dashWidth = 5;
  static const double _dashSpace = 4;

  _DashedBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(_radius),
    );
    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics();

    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        final next = distance + _dashWidth;
        canvas.drawPath(
          metric.extractPath(distance, next.clamp(0, metric.length)),
          paint,
        );
        distance = next + _dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _FotoLampiran {
  final XFile xfile;
  final Uint8List bytes;
  const _FotoLampiran(this.xfile, this.bytes);
}
