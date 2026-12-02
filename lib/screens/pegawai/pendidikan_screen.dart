import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../services/api_service.dart';

import '../../models/pegawai_data.dart';
import '../../models/user_role.dart';
import 'payroll_screen.dart' show formatRupiah;
import '../../theme/app_colors.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';

/// Ambil riwayat pendidikan pegawai yang sedang login dari REST API Laravel lokal.
Future<List<PendidikanItem>> _fetchPendidikan(AppUser? user) async {
  try {
    final res = await ApiService.getProfile();
    if (res['success'] == true && res['data'] != null && res['data']['pendidikan'] is List) {
      final list = res['data']['pendidikan'] as List;
      return list.map((row) {
        return PendidikanItem(
          jenjang: (row['jenjang'] ?? '-').toString(),
          jurusan: row['jurusan']?.toString(),
          namaSekolah: (row['nama_sekolah'] ?? row['institusi'])?.toString(),
          kotaLulus: row['kota_lulus']?.toString(),
          tahunLulus: (row['tahun_lulus'] ?? '-').toString(),
          noIjazah: row['no_ijazah']?.toString(),
        );
      }).toList();
    }
  } catch (e) {
    debugPrint('Error fetch pendidikan: $e');
  }
  return [];
}

/// Ambil slip Tunjangan Pendidikan terbaru milik pegawai yang sedang
/// login dari API Laravel lokal.
Future<PendidikanTunjanganDetail?> _fetchTunjanganSlip(AppUser? user) async {
  try {
    final res = await ApiService.getTunjanganPendidikan(nik: user?.nik);
    if (res['success'] == true && res['data'] != null) {
      final data = res['data'];
      final list = data['tunjangan_pendidikan'] as List?;
      if (list != null && list.isNotEmpty) {
        final slipRow = list.first as Map<String, dynamic>;
        return PendidikanTunjanganDetail(
          bulanLabel: (slipRow['bulan_label'] as String? ?? '2026').toUpperCase(),
          nik: user?.nik ?? (slipRow['nik'] as String? ?? ''),
          nama: (user?.name ?? (slipRow['name'] as String? ?? 'Pegawai')).toUpperCase(),
          golongan: (user?.golonganUntukSlip ?? '').toUpperCase(),
          unitKerja: (user?.unitKerja ?? '').toUpperCase(),
          jabatan: (user?.jabatan ?? '').toUpperCase(),
          gapok: (slipRow['gapok'] as num?)?.toInt() ?? 0,
          tunjanganIstri: (slipRow['tunjangan_istri'] as num?)?.toInt() ?? 0,
          tunjanganAnak: (slipRow['tunjangan_anak'] as num?)?.toInt() ?? 0,
          potonganKoperasi: (slipRow['potongan_koperasi'] as num?)?.toInt() ?? 0,
          potonganKas: (slipRow['potongan_kas'] as num?)?.toInt() ?? 0,
        );
      }
    }
  } catch (e) {
    debugPrint('Error fetch tunjangan slip: $e');
  }
  return null;
}

/// Halaman Pendidikan — riwayat jenjang pendidikan pegawai, ditutup dengan
/// tombol "Cek Detail" yang mengunduh slip Tunjangan Pendidikan & Potongan
/// dalam bentuk PDF.
class PendidikanScreen extends StatefulWidget {
  final AppUser? user;
  const PendidikanScreen({super.key, this.user});

  @override
  State<PendidikanScreen> createState() => _PendidikanScreenState();
}

class _PendidikanScreenState extends State<PendidikanScreen> {
  static const Color navy = Color(0xFF0D2C6E);

  bool _isGenerating = false;
  late Future<List<PendidikanItem>> _pendidikanFuture;

  @override
  void initState() {
    super.initState();
    _pendidikanFuture = _fetchPendidikan(widget.user);
  }

  Future<void> _refresh() async {
    setState(() => _pendidikanFuture = _fetchPendidikan(widget.user));
    await _pendidikanFuture;
  }

  @override
  Widget build(BuildContext context) {
    return FeatureScaffold(
      title: 'Pendidikan',
      subtitle: 'Riwayat jenjang pendidikan pegawai',
      icon: Icons.school_rounded,
      child: FutureBuilder<List<PendidikanItem>>(
        future: _pendidikanFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: GlassSurface(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'Gagal memuat data pendidikan: ${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary(context),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            );
          }

          final data = snapshot.data ?? [];

          if (data.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: const [
                  EmptyState(
                    icon: Icons.school_outlined,
                    message: 'Belum ada data pendidikan',
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: GlassSectionLabel('RIWAYAT PENDIDIKAN'),
                ),
                const SizedBox(height: 10),
                for (int i = 0; i < data.length; i++) ...[
                  _buildPendidikanCard(data[i], isTerakhir: i == 0),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 10),
                _buildCekDetailButton(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPendidikanCard(PendidikanItem item, {required bool isTerakhir}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassSurface(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      borderRadius: 18,
      blurSigma: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(
                label: item.jenjang,
                color: isDark
                    ? const Color(0xFF38BDF8)
                    : const Color(0xFF0284C7),
              ),
              const Spacer(),
              if (isTerakhir)
                Text(
                  'Terakhir',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary(context),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _fieldColumn('JURUSAN', item.jurusan ?? '—'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _fieldColumn('TAHUN LULUS', item.tahunLulus),
              ),
            ],
          ),
          if (item.namaSekolah != null) ...[
            const SizedBox(height: 14),
            _fieldColumn('NAMA SEKOLAH', item.namaSekolah!),
          ],
          if (item.kotaLulus != null) ...[
            const SizedBox(height: 14),
            _fieldColumn('KOTA LULUS', item.kotaLulus!),
          ],
        ],
      ),
    );
  }

  Widget _fieldColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary(context),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildCekDetailButton() {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [navy, Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.24),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: _isGenerating ? null : _downloadPendidikanPdf,
        icon: _isGenerating
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.description_outlined, size: 19),
        label: Text(
          _isGenerating ? 'Menyiapkan PDF...' : 'Cek Detail',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.black12,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Future<void> _downloadPendidikanPdf() async {
    setState(() => _isGenerating = true);
    try {
      final slip = await _fetchTunjanganSlip(widget.user);
      if (slip == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Belum ada data slip tunjangan pendidikan.'),
            ),
          );
        }
        return;
      }

      final bytes = await _generatePendidikanPdf(slip);
      final fileLabel = slip.bulanLabel.replaceAll(' ', '_');
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'TUNJANGAN_PENDIDIKAN_$fileLabel.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<Uint8List> _generatePendidikanPdf(
      PendidikanTunjanganDetail slip) async {
    final doc = pw.Document();
    const navyColor = PdfColor.fromInt(0xFF0D2C6E);
    const greyColor = PdfColor.fromInt(0xFF8C97A6);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  slip.perusahaan,
                  style: pw.TextStyle(
                    fontSize: 12.5,
                    fontWeight: pw.FontWeight.bold,
                    color: navyColor,
                  ),
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Center(
                child: pw.Text(
                  'DAFTAR TUNJANGAN PENDIDIKAN & POTONGAN BULAN : ${slip.bulanLabel}',
                  style: const pw.TextStyle(fontSize: 10.5, color: greyColor),
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Divider(color: greyColor, thickness: 0.7),
              pw.SizedBox(height: 10),
              _pdfIdentityRow('NIK', slip.nik),
              _pdfIdentityRow('NAMA', slip.nama),
              _pdfIdentityRow('GOLONGAN', slip.golongan),
              _pdfIdentityRow('UNIT KERJA', slip.unitKerja),
              _pdfIdentityRow('JABATAN', slip.jabatan),
              pw.SizedBox(height: 14),
              pw.Divider(color: greyColor, thickness: 0.7),
              pw.SizedBox(height: 10),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'PENDAPATAN',
                          style: pw.TextStyle(
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                            color: greyColor,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        _pdfLine('Gaji Pokok', slip.gapok),
                        _pdfLine('Tunjangan Istri', slip.tunjanganIstri),
                        _pdfLine('Tunjangan Anak', slip.tunjanganAnak),
                        pw.SizedBox(height: 4),
                        pw.Divider(color: greyColor, thickness: 0.5),
                        _pdfLine('Jumlah Pendapatan', slip.jumlahPendapatan,
                            bold: true, color: navyColor),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 18),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'POTONGAN (TRANDIST)',
                          style: pw.TextStyle(
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                            color: greyColor,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        _pdfLine('Potongan Koperasi', slip.potonganKoperasi),
                        _pdfLine('Potongan Kas', slip.potonganKas),
                        pw.SizedBox(height: 4),
                        pw.Divider(color: greyColor, thickness: 0.5),
                        _pdfLine('Jumlah Potongan Non-Insentif',
                            slip.jumlahPotonganNonInsentif,
                            bold: true, color: navyColor),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 16),
              pw.Divider(color: greyColor, thickness: 0.7),
              pw.SizedBox(height: 10),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'JUMLAH INSENTIF DITERIMA',
                    style: pw.TextStyle(
                      fontSize: 11.5,
                      fontWeight: pw.FontWeight.bold,
                      color: navyColor,
                    ),
                  ),
                  pw.Text(
                    formatRupiah(slip.jumlahInsentifDiterima),
                    style: pw.TextStyle(
                      fontSize: 11.5,
                      fontWeight: pw.FontWeight.bold,
                      color: navyColor,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Divider(color: greyColor, thickness: 0.7),
              pw.SizedBox(height: 6),
              pw.Text(
                'Slip gaji ini sudah disetujui oleh Direksi. Segala bentuk '
                'penyalahgunaan slip gaji bukan menjadi tanggung jawab '
                'Perumdam Tirta Darma Ayu.',
                style: const pw.TextStyle(fontSize: 8, color: greyColor),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  pw.Widget _pdfIdentityRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 70,
            child: pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
          ),
          pw.Text(': ', style: const pw.TextStyle(fontSize: 9)),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _pdfLine(
    String label,
    int value, {
    bool bold = false,
    PdfColor? color,
  }) {
    final style = pw.TextStyle(
      fontSize: 8.3,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: color,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(child: pw.Text(label, style: style)),
          pw.Text(formatRupiah(value), style: style),
        ],
      ),
    );
  }
}