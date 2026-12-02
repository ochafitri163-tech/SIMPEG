import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../models/pegawai_data.dart';
import '../../models/user_role.dart';
import '../../services/api_service.dart';
import 'payroll_screen.dart' show formatRupiah;
import '../../theme/app_colors.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';

/// Helper: konversi value (bisa num/double/int/String) ke int secara aman
int _toInt(dynamic val) {
  if (val == null) return 0;
  if (val is int) return val;
  if (val is double) return val.toInt();
  if (val is num) return val.toInt();
  if (val is String) {
    final cleaned = val.replaceAll(RegExp(r'[^0-9\-]'), '');
    return int.tryParse(cleaned) ?? 0;
  }
  return 0;
}

/// Helper untuk memetakan satu baris record (dari ApiService backend)
/// ke model [InsentifItem] dan [InsentifSlipDetail]
InsentifItem _rowToInsentifItem(Map<String, dynamic> row, AppUser user) {
  final int bulan = _toInt(row['bulan'] ?? (row['month'] ?? 0));
  final int tahun = _toInt(row['tahun'] ?? (row['year'] ?? 0));

  const bulanNames = [
    '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];

  String periode = (row['periode'] ?? '').toString().trim();
  if (periode.isEmpty || periode == '-') {
    if (bulan >= 1 && bulan <= 12) {
      periode = '${bulanNames[bulan]} ${tahun > 0 ? tahun : DateTime.now().year}';
    } else {
      periode = 'Tahun ${tahun > 0 ? tahun : DateTime.now().year}';
    }
  }

  final slip = InsentifSlipDetail(
    bulanLabel: periode.toUpperCase(),
    nik: (row['nik'] ?? user.nik).toString(),
    nama: (row['nama'] ?? user.name).toString(),
    golongan: (row['golongan'] ?? user.golonganUntukSlip).toString(),
    unitKerja: (row['unit_kerja'] ?? user.unitKerja).toString(),
    jabatan: (row['jabatan'] ?? user.jabatan).toString(),
    // Komponen Penerimaan Insentif (Non-Gapok PDAM)
    insentifJabatan: _toInt(row['insentif_jabatan'] ?? row['tunjangan_jabatan']),
    insentifPrestasi: _toInt(row['insentif_prestasi'] ?? row['tunjangan_prestasi']),
    insentifTransportasi: _toInt(row['insentif_transportasi'] ?? row['tunjangan_transportasi']),
    insentifPangan: _toInt(row['insentif_pangan'] ?? row['tunjangan_pangan']),
    insentifBpjsKesehatan: _toInt(row['insentif_bpjs_kesehatan'] ?? (row['tunjangan_bpjs_kesehatan'] ?? row['tunjangan_bpjskes'])),
    insentifPerumahan: _toInt(row['insentif_perumahan'] ?? row['tunjangan_perumahan']),
    insentifBpjsTenagaKerja: _toInt(row['insentif_bpjs_tenaga_kerja'] ?? (row['tunjangan_bpjs_tenaga_kerja'] ?? row['tunjangan_bpjstk'])),
    insentifPerusahaan: _toInt(row['insentif_perusahaan'] ?? row['tunjangan_perusahaan']),
    lembur: _toInt(row['lembur']),
    insentifPajak: _toInt(row['insentif_pajak'] ?? row['tunjangan_pajak']),
    insentifAirMinum: _toInt(row['insentif_air_minum'] ?? (row['tunjangan_air_minum'] ?? row['tunjangan_airminum'])),
    insentifKomunikasi: _toInt(row['insentif_komunikasi'] ?? row['tunjangan_komunikasi']),
    // Potongan Insentif
    potonganSanksiPerusahaan: _toInt(row['potongan_sanksi_perusahaan'] ?? row['potongan_sanksi']),
    potonganPmiLain: _toInt(row['potongan_pmi_lain'] ?? (row['potongan_trandist_pmi_lain'] ?? row['potongan_lain'])),
    potonganDapenma: _toInt(row['potongan_dapenma']),
    potonganBpjsTenagaKerja: _toInt(row['potongan_bpjs_tenaga_kerja'] ?? row['potongan_bpjstk']),
    potonganPerumahan: _toInt(row['potongan_perumahan']),
    potonganInsentifPerusahaan: _toInt(row['potongan_insentif_perusahaan'] ?? (row['potongan_tunjangan_perusahaan'] ?? row['potongan_tperusahaan'])),
    potonganKorpri: _toInt(row['potongan_korpri']),
    potonganPajak: _toInt(row['potongan_pajak']),
    potonganBpjsKesehatan: _toInt(row['potongan_bpjs_kesehatan'] ?? row['potongan_bpjskes']),
    // Potongan Non-Insentif
    potonganKoperasi: _toInt(row['potongan_koperasi']),
    potonganDarmaWanita: _toInt(row['potongan_darma_wanita'] ?? row['potongan_darmawanita']),
    potonganRekeningAirMinum: _toInt(row['potongan_rekening_air_minum'] ?? row['potongan_ledeng']),
    potonganKas: _toInt(row['potongan_kas']),
    potonganBankBjb: _toInt(row['potongan_bank_bjb'] ?? row['potongan_bjb']),
    potonganBankBjbs: _toInt(row['potongan_bank_bjbs'] ?? row['potongan_bjbs']),
    potonganBankBtn: _toInt(row['potongan_bank_btn'] ?? row['potongan_btn']),
    potonganBankBpr: _toInt(row['potongan_bank_bpr'] ?? row['potongan_bpr']),
    potonganAsuransi: _toInt(row['potongan_asuransi']),
    potonganZakatProfesi: _toInt(row['potongan_zakat_profesi'] ?? row['potongan_zakat']),
  );

  final calculatedJumlah = slip.jumlahDiterima;
  final explicitJumlah = _toInt(row['insentif_diterima'] ?? (row['nominal'] ?? row['jumlah']));

  return InsentifItem(
    judul: (row['judul'] ?? 'Slip Insentif $periode').toString(),
    periode: periode,
    jumlah: explicitJumlah > 0 ? explicitJumlah : calculatedJumlah,
    slip: slip,
  );
}

/// Ambil data insentif resmi pegawai dari backend Laravel (ApiService)
Future<List<InsentifItem>> _fetchInsentif(AppUser user) async {
  try {
    final res = await ApiService.getInsentif(nik: user.nik);
    if (res['success'] == true && res['data'] != null) {
      final data = res['data'];
      final List<InsentifItem> items = [];

      if (data['list'] is List && (data['list'] as List).isNotEmpty) {
        for (final item in (data['list'] as List)) {
          if (item is Map<String, dynamic>) {
            items.add(_rowToInsentifItem(item, user));
          } else if (item is Map) {
            items.add(_rowToInsentifItem(Map<String, dynamic>.from(item), user));
          }
        }
      } else if (data['insentif'] is Map) {
        items.add(_rowToInsentifItem(Map<String, dynamic>.from(data['insentif'] as Map), user));
      }

      if (items.isNotEmpty) {
        return items;
      }
    }
  } catch (e) {
    debugPrint('Gagal fetch insentif dari ApiService: $e');
  }

  return [];
}

/// Halaman Insentif — didesain mengikuti mockup UI (kartu ringkasan ungu
/// "Insentif · <periode>", daftar "Riwayat Insentif", dan tombol
/// "Cek Detail" yang mengunduh slip insentif & potongan lengkap dalam PDF).
class InsentifScreen extends StatefulWidget {
  final AppUser user;

  const InsentifScreen({super.key, required this.user});

  @override
  State<InsentifScreen> createState() => _InsentifScreenState();
}

class _InsentifScreenState extends State<InsentifScreen> {
  static const Color purpleStart = Color(0xFF9B59D9);
  static const Color purpleEnd = Color(0xFF6C3FB5);

  bool _isGenerating = false;
  late Future<List<InsentifItem>> _insentifFuture;

  @override
  void initState() {
    super.initState();
    _insentifFuture = _fetchInsentif(widget.user);
  }

  Future<void> _refresh() async {
    setState(() => _insentifFuture = _fetchInsentif(widget.user));
    await _insentifFuture;
  }

  @override
  Widget build(BuildContext context) {
    return FeatureScaffold(
      title: 'Insentif Pekerjaan',
      subtitle: 'Riwayat penerimaan insentif & slip resmi',
      icon: Icons.stars_rounded,
      child: FutureBuilder<List<InsentifItem>>(
        future: _insentifFuture,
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
                    'Gagal memuat data insentif: ${snapshot.error}',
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

          final riwayatSemua = snapshot.data ?? [];
          final InsentifItem? terbaru =
              riwayatSemua.isNotEmpty ? riwayatSemua.first : null;

          if (terbaru == null) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: const [
                  EmptyState(
                    icon: Icons.stars_outlined,
                    message: 'Belum ada data insentif',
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
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeroCard(terbaru),
                        const SizedBox(height: 24),
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: GlassSectionLabel('RIWAYAT INSENTIF'),
                        ),
                        const SizedBox(height: 10),
                        _buildRiwayatCard(riwayatSemua),
                        const SizedBox(height: 24),
                        _buildCekDetailButton(terbaru),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroCard(InsentifItem item) {
    final total = item.slip?.jumlahDiterima ?? item.jumlah;
    return GlassHeroBanner(
      label: 'Insentif Pekerjaan · ${item.periode}',
      amountText: formatRupiah(total),
      subtitle: item.judul,
      startColor: purpleStart,
      endColor: purpleEnd,
    );
  }

  Widget _buildRiwayatCard(List<InsentifItem> riwayat) {
    if (riwayat.isEmpty) {
      return InfoCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Text(
          'Belum ada riwayat insentif',
          style: TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary(context),
          ),
        ),
      );
    }
    const icons = [
      Icons.star_rounded,
      Icons.wb_sunny_rounded,
      Icons.check_box_rounded,
    ];
    return InfoCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          for (int i = 0; i < riwayat.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.divider(context)),
            InkWell(
              onTap: riwayat[i].slip == null
                  ? null
                  : () => _downloadInsentifPdf(riwayat[i]),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: Row(
                  children: [
                    GlassIconBox(
                      icon: icons[i % icons.length],
                      color: const Color(0xFF8E44AD),
                      size: 42,
                      iconSize: 20,
                      borderRadius: 12,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GlassTrailingRow(
                        gap: 8,
                        leading: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              riwayat[i].judul,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              riwayat[i].periode,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                        trailing: Text(
                          formatRupiah(
                              riwayat[i].slip?.jumlahDiterima ??
                                  riwayat[i].jumlah),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCekDetailButton(InsentifItem item) {
    return GlassPrimaryButton(
      label: _isGenerating ? 'Menyiapkan PDF...' : 'Cek Detail',
      icon: Icons.description_outlined,
      isLoading: _isGenerating,
      onPressed: () => _downloadInsentifPdf(item),
    );
  }

  Future<void> _downloadInsentifPdf(InsentifItem item) async {
    setState(() => _isGenerating = true);
    try {
      final bytes = await _generateInsentifPdf(item);
      final fileLabel =
          (item.slip?.bulanLabel ?? item.periode).replaceAll(' ', '_');
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'INSENTIF_$fileLabel.pdf',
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

  Future<Uint8List> _generateInsentifPdf(InsentifItem item) async {
    final doc = pw.Document();

    final slip = item.slip ??
        InsentifSlipDetail(
          perusahaan: 'PERUMDAM TIRTA DARMA AYU KAB. INDRAMAYU',
          bulanLabel: item.periode.toUpperCase(),
          nik: widget.user.nik,
          nama: widget.user.name,
          golongan: widget.user.golonganUntukSlip,
          unitKerja: widget.user.unitKerja,
          jabatan: widget.user.jabatan,
          insentifJabatan: 0,
          insentifPrestasi: 0,
          insentifTransportasi: 0,
          insentifPangan: 0,
          insentifBpjsKesehatan: 0,
          insentifPerumahan: 0,
          insentifBpjsTenagaKerja: 0,
          insentifPerusahaan: 0,
          lembur: 0,
          insentifPajak: 0,
          insentifAirMinum: 0,
          insentifKomunikasi: 0,
          potonganSanksiPerusahaan: 0,
          potonganPmiLain: 0,
          potonganDapenma: 0,
          potonganBpjsTenagaKerja: 0,
          potonganPerumahan: 0,
          potonganInsentifPerusahaan: 0,
          potonganKorpri: 0,
          potonganPajak: 0,
          potonganBpjsKesehatan: 0,
          potonganKoperasi: 0,
          potonganDarmaWanita: 0,
          potonganRekeningAirMinum: 0,
          potonganKas: 0,
          potonganBankBjb: 0,
          potonganBankBjbs: 0,
          potonganBankBtn: 0,
          potonganBankBpr: 0,
          potonganAsuransi: 0,
          potonganZakatProfesi: 0,
        );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        build: (context) => _buildSlipPdfContent(slip),
      ),
    );

    return doc.save();
  }

  String _formatNominal(int value) {
    final str = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final posFromRight = str.length - i;
      buffer.write(str[i]);
      if (posFromRight > 1 && posFromRight % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  pw.Widget _pdfRowItem(
    String label,
    dynamic value, {
    bool bold = false,
    double labelWidth = 155,
    double numberWidth = 65,
    bool isNumber = true,
  }) {
    final style = pw.TextStyle(
      fontSize: 8.2,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: PdfColors.black,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 0.9),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: labelWidth,
            child: pw.Text(label, style: style),
          ),
          pw.Text(' : ', style: style),
          if (isNumber)
            pw.SizedBox(
              width: numberWidth,
              child: pw.Text(
                value is int ? _formatNominal(value) : value.toString(),
                textAlign: pw.TextAlign.right,
                style: style,
              ),
            )
          else
            pw.Expanded(
              child: pw.Text(value.toString(), style: style),
            ),
        ],
      ),
    );
  }

  pw.Widget _buildSlipPdfContent(InsentifSlipDetail slip) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          'PERUMDAM TIRTA DARMA AYU KAB. INDRAMAYU',
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          'DAFTAR INSENTIF PEKERJAAN & POTONGAN BULAN : ${slip.bulanLabel}',
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black,
          ),
        ),
        pw.SizedBox(height: 16),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Left Column (Identitas & Insentif)
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _pdfRowItem('NIK', slip.nik, isNumber: false),
                  _pdfRowItem('NAMA', slip.nama.toUpperCase(), isNumber: false),
                  _pdfRowItem('GOLONGAN', slip.golongan, isNumber: false),
                  _pdfRowItem('UNIT KERJA', slip.unitKerja.toUpperCase(),
                      isNumber: false),
                  _pdfRowItem('JABATAN', slip.jabatan.toUpperCase(),
                      isNumber: false),
                  _pdfRowItem('INSENTIF JABATAN', slip.insentifJabatan),
                  _pdfRowItem('INSENTIF PRESTASI', slip.insentifPrestasi),
                  _pdfRowItem(
                      'INSENTIF TRANSPORTASI', slip.insentifTransportasi),
                  _pdfRowItem('INSENTIF PANGAN', slip.insentifPangan),
                  _pdfRowItem(
                      'INSENTIF BPJS KESEHATAN', slip.insentifBpjsKesehatan),
                  _pdfRowItem('INSENTIF PERUMAHAN', slip.insentifPerumahan),
                  _pdfRowItem('INSENTIF BPJS TENAGA KERJA',
                      slip.insentifBpjsTenagaKerja),
                  _pdfRowItem(
                      'INSENTIF PERUSAHAAN', slip.insentifPerusahaan),
                  _pdfRowItem('LEMBUR', slip.lembur),
                  _pdfRowItem('INSENTIF PAJAK', slip.insentifPajak),
                  _pdfRowItem('INSENTIF AIR MINUM', slip.insentifAirMinum),
                  _pdfRowItem('INSENTIF KOMUNIKASI', slip.insentifKomunikasi),
                  _pdfRowItem('JUMLAH INSENTIF', slip.jumlahInsentif,
                      bold: true),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'SLIP INSENTIF INI SUDAH DISETUJUI OLEH DIREKSI\nNAMUN SEGALA BENTUK PENYALAH GUNAAN SLIP\nBUKAN MENJADI TANGGUNG JAWAB KAMI.',
                    style: pw.TextStyle(
                      fontSize: 7.5,
                      fontStyle: pw.FontStyle.italic,
                      color: PdfColors.black,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 25),
            // Right Column (Potongan)
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(height: 38), // sejajar dengan UNIT KERJA
                  _pdfRowItem('POTONGAN SANKSI PERUSAHAAN',
                      slip.potonganSanksiPerusahaan,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN PMI / LAIN-LAIN',
                      slip.potonganPmiLain,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN DAPENMA', slip.potonganDapenma,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN BPJS TENAGA KERJA',
                      slip.potonganBpjsTenagaKerja,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN PERUMAHAN', slip.potonganPerumahan,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN INSENTIF PERUSAHAAN',
                      slip.potonganInsentifPerusahaan,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN KORPRI', slip.potonganKorpri,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN PAJAK', slip.potonganPajak,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN BPJS KESEHATAN',
                      slip.potonganBpjsKesehatan,
                      labelWidth: 195),
                  _pdfRowItem('JUMLAH POTONGAN INSENTIF',
                      slip.jumlahPotonganInsentif,
                      bold: true, labelWidth: 195),
                  _pdfRowItem('POTONGAN KOPERASI', slip.potonganKoperasi,
                      labelWidth: 195),
                  _pdfRowItem(
                      'POTONGAN DARMA WANITA', slip.potonganDarmaWanita,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN REKENING AIR MINUM',
                      slip.potonganRekeningAirMinum,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN KAS', slip.potonganKas,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN BANK BJB', slip.potonganBankBjb,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN BANK BJBS', slip.potonganBankBjbs,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN BANK BTN', slip.potonganBankBtn,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN BANK BPR', slip.potonganBankBpr,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN ASURANSI', slip.potonganAsuransi,
                      labelWidth: 195),
                  _pdfRowItem('POTONGAN ZAKAT PROFESI',
                      slip.potonganZakatProfesi,
                      labelWidth: 195),
                  _pdfRowItem('JUMLAH POTONGAN NON-INSENTIF',
                      slip.jumlahPotonganNonInsentif,
                      bold: true, labelWidth: 195),
                  _pdfRowItem(
                      'JUMLAH INSENTIF DITERIMA', slip.jumlahDiterima,
                      bold: true, labelWidth: 195),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}