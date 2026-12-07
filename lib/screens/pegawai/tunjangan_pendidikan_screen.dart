import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/pegawai_data.dart';
import '../../models/user_role.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/period_helper.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';
import '../../widgets/insentif_rincian_card.dart';
import '../../widgets/previous_period_widgets.dart';
import 'payroll_screen.dart' show formatRupiah;

// ============================================================================
// MODEL & HELPER DATA
// ============================================================================

/// Model resmi rincian Tunjangan Pendidikan pegawai dari tabel `tunjangan_pendidikan`
class TunjanganPendidikanItem {
  final int? id;
  final String tahun;
  final String bulanLabel;
  final String tanggalCair;
  final String status;
  final int gapok;
  final int tunjanganIstri;
  final int tunjanganAnak;
  final int potonganKoperasi;
  final int potonganKas;

  const TunjanganPendidikanItem({
    this.id,
    required this.tahun,
    required this.bulanLabel,
    required this.tanggalCair,
    required this.status,
    required this.gapok,
    required this.tunjanganIstri,
    required this.tunjanganAnak,
    required this.potonganKoperasi,
    required this.potonganKas,
  });

  int get totalPendapatan => gapok + tunjanganIstri + tunjanganAnak;
  int get totalPotongan => potonganKoperasi + potonganKas;
  int get totalDiterima => totalPendapatan - totalPotongan;
}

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

InsentifItem _rowToInsentifItem(
    Map<String, dynamic> row, Map<String, String> profile) {
  final int bulan = _toInt(row['bulan'] ?? (row['month'] ?? 0));
  final int tahun = _toInt(row['tahun'] ?? (row['year'] ?? 0));

  const bulanNames = [
    '',
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember'
  ];

  String periode = (row['periode'] ?? '').toString().trim();
  if (periode.isEmpty || periode == '-') {
    if (bulan >= 1 && bulan <= 12) {
      periode =
          '${bulanNames[bulan]} ${tahun > 0 ? tahun : DateTime.now().year}';
    } else {
      periode = 'Tahun ${tahun > 0 ? tahun : DateTime.now().year}';
    }
  }

  final slip = InsentifSlipDetail(
    bulanLabel: periode.toUpperCase(),
    nik: (row['nik'] ?? profile['nik'] ?? '-').toString(),
    nama: (row['nama'] ?? profile['nama'] ?? '-').toString(),
    golongan: (row['golongan'] ?? profile['golongan'] ?? '-').toString(),
    unitKerja: (row['unit_kerja'] ?? profile['unitKerja'] ?? '-').toString(),
    jabatan: (row['jabatan'] ?? profile['jabatan'] ?? '-').toString(),
    // Komponen Penerimaan Insentif (Non-Gapok PDAM)
    insentifJabatan:
        _toInt(row['insentif_jabatan'] ?? row['tunjangan_jabatan']),
    insentifPrestasi:
        _toInt(row['insentif_prestasi'] ?? row['tunjangan_prestasi']),
    insentifTransportasi:
        _toInt(row['insentif_transportasi'] ?? row['tunjangan_transportasi']),
    insentifPangan: _toInt(row['insentif_pangan'] ?? row['tunjangan_pangan']),
    insentifBpjsKesehatan: _toInt(row['insentif_bpjs_kesehatan'] ??
        (row['tunjangan_bpjs_kesehatan'] ?? row['tunjangan_bpjskes'])),
    insentifPerumahan:
        _toInt(row['insentif_perumahan'] ?? row['tunjangan_perumahan']),
    insentifBpjsTenagaKerja: _toInt(row['insentif_bpjs_tenaga_kerja'] ??
        (row['tunjangan_bpjs_tenaga_kerja'] ?? row['tunjangan_bpjstk'])),
    insentifPerusahaan:
        _toInt(row['insentif_perusahaan'] ?? row['tunjangan_perusahaan']),
    lembur: _toInt(row['lembur']),
    insentifPajak: _toInt(row['insentif_pajak'] ?? row['tunjangan_pajak']),
    insentifAirMinum: _toInt(row['insentif_air_minum'] ??
        (row['tunjangan_air_minum'] ?? row['tunjangan_airminum'])),
    insentifKomunikasi:
        _toInt(row['insentif_komunikasi'] ?? row['tunjangan_komunikasi']),
    // Potongan Insentif
    potonganSanksiPerusahaan:
        _toInt(row['potongan_sanksi_perusahaan'] ?? row['potongan_sanksi']),
    potonganPmiLain: _toInt(row['potongan_pmi_lain'] ??
        (row['potongan_trandist_pmi_lain'] ?? row['potongan_lain'])),
    potonganDapenma: _toInt(row['potongan_dapenma']),
    potonganBpjsTenagaKerja:
        _toInt(row['potongan_bpjs_tenaga_kerja'] ?? row['potongan_bpjstk']),
    potonganPerumahan: _toInt(row['potongan_perumahan']),
    potonganInsentifPerusahaan: _toInt(row['potongan_insentif_perusahaan'] ??
        (row['potongan_tunjangan_perusahaan'] ??
            row['potongan_tperusahaan'])),
    potonganKorpri: _toInt(row['potongan_korpri']),
    potonganPajak: _toInt(row['potongan_pajak']),
    potonganBpjsKesehatan:
        _toInt(row['potongan_bpjs_kesehatan'] ?? row['potongan_bpjskes']),
    // Potongan Non-Insentif
    potonganKoperasi: _toInt(row['potongan_koperasi']),
    potonganDarmaWanita: _toInt(
        row['potongan_darma_wanita'] ?? row['potongan_darmawanita']),
    potonganRekeningAirMinum: _toInt(
        row['potongan_rekening_air_minum'] ?? row['potongan_ledeng']),
    potonganKas: _toInt(row['potongan_kas']),
    potonganBankBjb:
        _toInt(row['potongan_bank_bjb'] ?? row['potongan_bjb']),
    potonganBankBjbs:
        _toInt(row['potongan_bank_bjbs'] ?? row['potongan_bjbs']),
    potonganBankBtn:
        _toInt(row['potongan_bank_btn'] ?? row['potongan_btn']),
    potonganBankBpr:
        _toInt(row['potongan_bank_bpr'] ?? row['potongan_bpr']),
    potonganAsuransi: _toInt(row['potongan_asuransi']),
    potonganZakatProfesi:
        _toInt(row['potongan_zakat_profesi'] ?? row['potongan_zakat']),
  );

  final calculatedJumlah = slip.jumlahDiterima;
  final explicitJumlah =
      _toInt(row['insentif_diterima'] ?? (row['nominal'] ?? row['jumlah']));

  return InsentifItem(
    judul: (row['judul'] ?? 'Slip Insentif $periode').toString(),
    periode: periode,
    jumlah: explicitJumlah > 0 ? explicitJumlah : calculatedJumlah,
    slip: slip,
  );
}

Future<Map<String, String>> _fetchPegawaiProfile(AppUser? user) async {
  String nik = user?.nik ?? '';
  String nama = user?.name ?? '';
  String golongan = user?.golonganUntukSlip ?? '';
  String unitKerja = user?.unitKerja ?? '';
  String jabatan = user?.jabatan ?? '';

  if (nik.isEmpty) {
    try {
      final prefs = await SharedPreferences.getInstance();
      nik = prefs.getString('user_nik') ?? '';
      nama = prefs.getString('user_nama') ?? nama;
      jabatan = prefs.getString('user_jabatan') ?? jabatan;
    } catch (_) {}
  }

  return {
    'nik': nik.isEmpty ? '-' : nik,
    'nama': nama.isEmpty ? '-' : nama,
    'golongan': golongan.isEmpty ? '-' : golongan,
    'unitKerja': unitKerja.isEmpty ? '-' : unitKerja,
    'jabatan': jabatan.isEmpty ? '-' : jabatan,
  };
}

/// Mengambil data resmi Tunjangan Pendidikan dari tabel `tunjangan_pendidikan`
/// yang memuat rincian asli GAPOK, Tunjangan Istri/Anak, dan Potongan,
/// diurutkan dari periode terbaru ke terlama.
Future<List<TunjanganPendidikanItem>> _fetchTunjanganPendidikan(
    AppUser? user) async {
  final nik = user?.nik;
  if (nik != null && nik.isNotEmpty && nik != '-') {
    try {
      final res = await ApiService.getTunjanganPendidikan(nik: nik);
      if (res['success'] == true && res['data'] != null) {
        final data = res['data'];
        final List<TunjanganPendidikanItem> items = [];
        final rawList = data['tunjangan_pendidikan'] ?? data['list'];
        if (rawList is List && rawList.isNotEmpty) {
          for (final item in rawList) {
            final map = Map<String, dynamic>.from(item as Map);
            final bulanLabel =
                (map['bulan_label'] ?? '${map['tahun'] ?? DateTime.now().year}')
                    .toString()
                    .trim();
            final yearMatch = RegExp(r'\b(20\d\d)\b').firstMatch(bulanLabel);
            final tahun = yearMatch?.group(1) ??
                (map['tahun'] ?? DateTime.now().year).toString();

            String tanggalCair = (map['tanggal_cair'] ?? '').toString();
            if (tanggalCair.isEmpty || tanggalCair == '-') {
              final createdAt = (map['created_at'] ?? '').toString();
              if (createdAt.isNotEmpty) {
                try {
                  final dt = DateTime.parse(createdAt);
                  tanggalCair =
                      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
                } catch (_) {
                  tanggalCair = '-';
                }
              } else {
                tanggalCair = '-';
              }
            }

            items.add(TunjanganPendidikanItem(
              id: _toInt(map['id']),
              tahun: tahun,
              bulanLabel: bulanLabel,
              tanggalCair: tanggalCair,
              status: (map['status'] ?? 'Diterbitkan').toString(),
              gapok: _toInt(map['gapok']),
              tunjanganIstri: _toInt(map['tunjangan_istri']),
              tunjanganAnak: _toInt(map['tunjangan_anak']),
              potonganKoperasi: _toInt(map['potongan_koperasi']),
              potonganKas: _toInt(map['potongan_kas']),
            ));
          }
          if (items.isNotEmpty) {
            return sortByPeriodDesc(
              items,
              labelOf: (e) => e.bulanLabel,
              idOf: (e) => e.id ?? 0,
              dedupeByPeriod: true,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Gagal fetch tunjangan_pendidikan: $e');
    }
  }

  return [];
}

Future<List<InsentifItem>> _fetchInsentif(
    AppUser? user, Map<String, String> profile) async {
  final nik = profile['nik'] ?? user?.nik ?? '';

  if (nik.isNotEmpty && nik != '-') {
    try {
      final res = await ApiService.getInsentif(nik: nik);
      if (res['success'] == true && res['data'] != null) {
        final data = res['data'];
        final List<InsentifItem> items = [];

        if (data['list'] is List && (data['list'] as List).isNotEmpty) {
          for (final item in (data['list'] as List)) {
            if (item is Map<String, dynamic>) {
              items.add(_rowToInsentifItem(item, profile));
            } else if (item is Map) {
              items.add(_rowToInsentifItem(
                  Map<String, dynamic>.from(item), profile));
            }
          }
        } else if (data['insentif'] is Map) {
          items.add(_rowToInsentifItem(
              Map<String, dynamic>.from(data['insentif'] as Map), profile));
        }

        if (items.isNotEmpty) {
          return sortByPeriodDesc(
            items,
            labelOf: (e) => e.periode,
            dedupeByPeriod: true,
          );
        }
      }
    } catch (e) {
      debugPrint('Gagal fetch insentif: $e');
    }
  }

  return [];
}

// ============================================================================
// PDF HELPERS & BUILDERS (SHARED)
// ============================================================================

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

/// Page 1: Dokumen Resmi Tunjangan Pendidikan
pw.Widget _buildPendidikanPdfContent({
  required TunjanganPendidikanItem item,
  required Map<String, String> profile,
}) {
  final gapok = item.gapok;
  final tunjIstri = item.tunjanganIstri;
  final tunjAnak = item.tunjanganAnak;
  final potKoperasi = item.potonganKoperasi;
  final potKas = item.potonganKas;

  final totPendapatan = item.totalPendapatan;
  final totPotongan = item.totalPotongan;
  final diterima = item.totalDiterima;
  final periodeLabel = item.bulanLabel.trim().isNotEmpty
      ? item.bulanLabel.toUpperCase()
      : item.tahun.toUpperCase();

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
        'DAFTAR TUNJANGAN PENDIDIKAN & POTONGAN BULAN : $periodeLabel',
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
          // Left Column
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _pdfRowItem('NIK', profile['nik'] ?? '-', isNumber: false),
                _pdfRowItem('NAMA', (profile['nama'] ?? '-').toUpperCase(),
                    isNumber: false),
                _pdfRowItem('GOLONGAN', profile['golongan'] ?? '-',
                    isNumber: false),
                _pdfRowItem('UNIT KERJA',
                    (profile['unitKerja'] ?? '-').toUpperCase(),
                    isNumber: false),
                _pdfRowItem('JABATAN',
                    (profile['jabatan'] ?? '-').toUpperCase(),
                    isNumber: false),
                _pdfRowItem('GAPOK', gapok),
                _pdfRowItem('TUNJANGAN ISTRI', tunjIstri),
                _pdfRowItem('TUNJANGAN ANAK', tunjAnak),
                _pdfRowItem('JUMLAH PENDAPATAN', totPendapatan, bold: true),
              ],
            ),
          ),
          pw.SizedBox(width: 25),
          // Right Column
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(height: 52), // sejajar dengan GAPOK
                _pdfRowItem('POTONGAN KOPERASI', potKoperasi, labelWidth: 195),
                _pdfRowItem('POTONGAN KAS', potKas, labelWidth: 195),
                _pdfRowItem('JUMLAH POTONGAN NON-INSENTIF', totPotongan,
                    bold: true, labelWidth: 195),
                _pdfRowItem('JUMLAH INSENTIF DITERIMA', diterima,
                    bold: true, labelWidth: 195),
              ],
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 14),
      pw.Align(
        alignment: pw.Alignment.centerLeft,
        child: pw.Text(
          'SLIP TUNJANGAN PENDIDIKAN INI SUDAH DISETUJUI OLEH DIREKSI NAMUN SEGALA BENTUK PENYALAH GUNAAN SLIP TUNJANGAN PENDIDIKAN BUKAN MENJADI TANGGUNG JAWAB PERUMDAM TIRTA DARMA AYU.',
          style: pw.TextStyle(
            fontSize: 7.5,
            fontStyle: pw.FontStyle.italic,
            color: PdfColors.black,
          ),
        ),
      ),
    ],
  );
}

/// Page 2: Dokumen Resmi Insentif Pekerjaan
pw.Widget _buildInsentifPdfContent(InsentifSlipDetail slip) {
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
                _pdfRowItem('INSENTIF TRANSPORTASI', slip.insentifTransportasi),
                _pdfRowItem('INSENTIF PANGAN', slip.insentifPangan),
                _pdfRowItem(
                    'INSENTIF BPJS KESEHATAN', slip.insentifBpjsKesehatan),
                _pdfRowItem('INSENTIF PERUMAHAN', slip.insentifPerumahan),
                _pdfRowItem(
                    'INSENTIF BPJS TENAGA KERJA', slip.insentifBpjsTenagaKerja),
                _pdfRowItem('INSENTIF PERUSAHAAN', slip.insentifPerusahaan),
                _pdfRowItem('LEMBUR', slip.lembur),
                _pdfRowItem('INSENTIF PAJAK', slip.insentifPajak),
                _pdfRowItem('INSENTIF AIR MINUM', slip.insentifAirMinum),
                _pdfRowItem('INSENTIF KOMUNIKASI', slip.insentifKomunikasi),
                _pdfRowItem('JUMLAH INSENTIF', slip.jumlahInsentif, bold: true),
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
                _pdfRowItem(
                    'POTONGAN SANKSI PERUSAHAAN', slip.potonganSanksiPerusahaan,
                    labelWidth: 195),
                _pdfRowItem('POTONGAN PMI / LAIN-LAIN', slip.potonganPmiLain,
                    labelWidth: 195),
                _pdfRowItem('POTONGAN DAPENMA', slip.potonganDapenma,
                    labelWidth: 195),
                _pdfRowItem(
                    'POTONGAN BPJS TENAGA KERJA', slip.potonganBpjsTenagaKerja,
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
                _pdfRowItem(
                    'POTONGAN BPJS KESEHATAN', slip.potonganBpjsKesehatan,
                    labelWidth: 195),
                _pdfRowItem(
                    'JUMLAH POTONGAN INSENTIF', slip.jumlahPotonganInsentif,
                    bold: true, labelWidth: 195),
                _pdfRowItem('POTONGAN KOPERASI', slip.potonganKoperasi,
                    labelWidth: 195),
                _pdfRowItem('POTONGAN DARMA WANITA', slip.potonganDarmaWanita,
                    labelWidth: 195),
                _pdfRowItem(
                    'POTONGAN REKENING AIR MINUM', slip.potonganRekeningAirMinum,
                    labelWidth: 195),
                _pdfRowItem('POTONGAN KAS', slip.potonganKas, labelWidth: 195),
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
                _pdfRowItem('POTONGAN ZAKAT PROFESI', slip.potonganZakatProfesi,
                    labelWidth: 195),
                _pdfRowItem('JUMLAH POTONGAN NON-INSENTIF',
                    slip.jumlahPotonganNonInsentif,
                    bold: true, labelWidth: 195),
                _pdfRowItem('JUMLAH INSENTIF DITERIMA', slip.jumlahDiterima,
                    bold: true, labelWidth: 195),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}

// ============================================================================
// SHARED UI SECTIONS
// ============================================================================

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Row(
        children: [
          GlassIconBox(
            icon: icon,
            color: accentColor,
            size: 34,
            iconSize: 17,
            borderRadius: 10,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color:
                        AppColors.textSecondary(context).withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PendidikanDetailBlock extends StatelessWidget {
  final TunjanganPendidikanItem item;
  final ValueChanged<TunjanganPendidikanItem> onDownloadPdf;

  static const Color tealStart = Color(0xFF16A085);
  static const Color tealEnd = Color(0xFF0E745E);

  const _PendidikanDetailBlock({
    required this.item,
    required this.onDownloadPdf,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassHeroBanner(
          label: 'Tunjangan Pendidikan · ${item.bulanLabel}',
          amountText: formatRupiah(item.totalDiterima),
          subtitle: 'Tunjangan Pendidikan Tahun ${item.tahun}',
          startColor: tealStart,
          endColor: tealEnd,
          showDownloadIcon: true,
          onTap: () => onDownloadPdf(item),
        ),
        const SizedBox(height: 18),
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: GlassSectionLabel('RINCIAN KOMPONEN'),
        ),
        InfoCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlipComponentRow(
                label: 'Gaji Pokok (GAPOK)',
                value: formatRupiah(item.gapok),
              ),
              if (item.tunjanganIstri > 0)
                SlipComponentRow(
                  label: 'Tunjangan Istri',
                  value: formatRupiah(item.tunjanganIstri),
                ),
              if (item.tunjanganAnak > 0)
                SlipComponentRow(
                  label: 'Tunjangan Anak',
                  value: formatRupiah(item.tunjanganAnak),
                ),
              SlipComponentRow(
                label: 'Jumlah Pendapatan',
                value: formatRupiah(item.totalPendapatan),
                isSubtotal: true,
              ),
              const SizedBox(height: 4),
              Divider(height: 1, color: AppColors.divider(context)),
              const SizedBox(height: 4),
              SlipComponentRow(
                label: 'Potongan Koperasi',
                value: formatRupiah(item.potonganKoperasi),
              ),
              SlipComponentRow(
                label: 'Potongan Kas',
                value: formatRupiah(item.potonganKas),
              ),
              if (item.totalPotongan > 0)
                SlipComponentRow(
                  label: 'Jumlah Potongan',
                  value: '- ${formatRupiah(item.totalPotongan)}',
                  isSubtotal: true,
                ),
              const SizedBox(height: 12),
              GlassHighlightRow(
                label: 'Total Diterima',
                subtitle: 'Bersih non-potongan',
                value: formatRupiah(item.totalDiterima),
                accentColor: tealStart,
                valueFontSize: 16.5,
              ),
              const SizedBox(height: 10),
              InfoRow(
                label: 'Tanggal Pencairan',
                value: item.tanggalCair,
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Status',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                  StatusBadge.auto(item.status),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InsentifDetailBlock extends StatelessWidget {
  final InsentifItem item;
  final ValueChanged<InsentifItem> onDownloadPdf;

  static const Color purpleStart = Color(0xFF9B59D9);
  static const Color purpleEnd = Color(0xFF6C3FB5);

  const _InsentifDetailBlock({
    required this.item,
    required this.onDownloadPdf,
  });

  @override
  Widget build(BuildContext context) {
    final total = item.slip?.jumlahDiterima ?? item.jumlah;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassHeroBanner(
          label: 'Insentif Pekerjaan · ${item.periode}',
          amountText: formatRupiah(total),
          subtitle: item.judul,
          startColor: purpleStart,
          endColor: purpleEnd,
          showDownloadIcon: true,
          onTap: () => onDownloadPdf(item),
        ),
        const SizedBox(height: 18),
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: GlassSectionLabel('RINCIAN KOMPONEN'),
        ),
        InsentifRincianCard(item: item),
      ],
    );
  }
}

// ============================================================================
// MAIN WIDGET SCREEN
// ============================================================================

class TunjanganPendidikanScreen extends StatefulWidget {
  final AppUser? user;
  const TunjanganPendidikanScreen({super.key, this.user});

  @override
  State<TunjanganPendidikanScreen> createState() =>
      _TunjanganPendidikanScreenState();
}

class _TunjanganPendidikanScreenState extends State<TunjanganPendidikanScreen> {
  late Future<Map<String, String>> _profileFuture;
  late Future<List<TunjanganPendidikanItem>> _pendidikanFuture;
  late Future<List<InsentifItem>> _insentifFuture;

  bool _isGeneratingPdf = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  void _loadAllData() {
    _profileFuture = _fetchPegawaiProfile(widget.user);
    _pendidikanFuture = _fetchTunjanganPendidikan(widget.user);
    _insentifFuture = _profileFuture.then((profile) {
      return _fetchInsentif(widget.user, profile);
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _loadAllData();
    });
    await Future.wait([_pendidikanFuture, _insentifFuture]);
  }

  Future<void> _downloadPendidikanPdf(TunjanganPendidikanItem item) async {
    setState(() => _isGeneratingPdf = true);
    try {
      final profile = await _profileFuture;
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          build: (context) => _buildPendidikanPdfContent(
            item: item,
            profile: profile,
          ),
        ),
      );
      final bytes = await doc.save();
      final fileLabel = item.bulanLabel.replaceAll(' ', '_');
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'TUNJANGAN_PENDIDIKAN_$fileLabel.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF Tunjangan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Future<void> _downloadInsentifPdf(InsentifItem item) async {
    setState(() => _isGeneratingPdf = true);
    try {
      final profile = await _profileFuture;
      final slip = item.slip ??
          InsentifSlipDetail(
            bulanLabel: item.periode.toUpperCase(),
            nik: profile['nik'] ?? '-',
            nama: profile['nama'] ?? '-',
            golongan: profile['golongan'] ?? '-',
            unitKerja: profile['unitKerja'] ?? '-',
            jabatan: profile['jabatan'] ?? '-',
          );

      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          build: (context) => _buildInsentifPdfContent(slip),
        ),
      );

      final bytes = await doc.save();
      final fileLabel =
          (item.slip?.bulanLabel ?? item.periode).replaceAll(' ', '_');
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'INSENTIF_$fileLabel.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF Insentif: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  /// Mengunduh SATU file PDF gabungan periode terbaru:
  /// Page 1 Tunjangan Pendidikan, Page 2 Insentif Pekerjaan.
  Future<void> _downloadCombinedPdf(
    TunjanganPendidikanItem? pendItem,
    InsentifItem? insItem,
  ) async {
    if (pendItem == null && insItem == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada data tunjangan pendidikan maupun insentif.'),
        ),
      );
      return;
    }

    setState(() => _isGeneratingPdf = true);
    try {
      final profile = await _profileFuture;
      final doc = pw.Document();

      if (pendItem != null) {
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4.landscape,
            margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 24),
            build: (context) => _buildPendidikanPdfContent(
              item: pendItem,
              profile: profile,
            ),
          ),
        );
      }

      if (insItem != null) {
        final activeInsSlip = insItem.slip ??
            InsentifSlipDetail(
              bulanLabel: insItem.periode.toUpperCase(),
              nik: profile['nik'] ?? '-',
              nama: profile['nama'] ?? '-',
              golongan: profile['golongan'] ?? '-',
              unitKerja: profile['unitKerja'] ?? '-',
              jabatan: profile['jabatan'] ?? '-',
            );
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4.landscape,
            margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 24),
            build: (context) => _buildInsentifPdfContent(activeInsSlip),
          ),
        );
      }

      final bytes = await doc.save();
      final periodLabel = (pendItem?.bulanLabel ?? insItem?.periode ?? '')
          .replaceAll(' ', '_');
      final fileSuffix =
          periodLabel.isNotEmpty ? periodLabel : '${DateTime.now().year}';
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'TUNJANGAN_PENDIDIKAN_DAN_INSENTIF_$fileSuffix.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF Gabungan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Widget _buildCekDetailButton(
    TunjanganPendidikanItem? latestPend,
    InsentifItem? latestIns,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassPrimaryButton(
          label:
              _isGeneratingPdf ? 'Menyiapkan PDF Gabungan...' : 'Cek Detail',
          icon: Icons.description_outlined,
          isLoading: _isGeneratingPdf,
          onPressed: () => _downloadCombinedPdf(latestPend, latestIns),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'Tombol di atas mengunduh slip resmi gabungan Tunjangan Pendidikan & Insentif Pekerjaan (1 file PDF)',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary(context),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return FeatureScaffold(
      title: 'Tunjangan Pendidikan & Insentif Pekerjaan',
      subtitle: 'Rincian tunjangan pendidikan & insentif pekerjaan terbaru',
      icon: Icons.school_rounded,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<TunjanganPendidikanItem>>(
          future: _pendidikanFuture,
          builder: (context, pendSnapshot) {
            return FutureBuilder<List<InsentifItem>>(
              future: _insentifFuture,
              builder: (context, insSnapshot) {
                final isLoading =
                    pendSnapshot.connectionState == ConnectionState.waiting &&
                        insSnapshot.connectionState == ConnectionState.waiting;

                if (isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                final pendData = pendSnapshot.data ?? [];
                final insData = insSnapshot.data ?? [];

                final latestPendidikan =
                    pendData.isNotEmpty ? pendData.first : null;
                final latestInsentif =
                    insData.isNotEmpty ? insData.first : null;
                final prevPendidikan = pendData.length > 1
                    ? pendData.sublist(1)
                    : <TunjanganPendidikanItem>[];
                final prevInsentif =
                    insData.length > 1 ? insData.sublist(1) : <InsentifItem>[];

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // ==================================================
                            // BAGIAN 1: TUNJANGAN PENDIDIKAN (PERIODE TERBARU)
                            // ==================================================
                            const _SectionHeader(
                              title: 'RINCIAN TUNJANGAN PENDIDIKAN',
                              subtitle:
                                  'Ketuk kartu untuk mengunduh slip PDF resmi tunjangan',
                              icon: Icons.school_rounded,
                              accentColor: Color(0xFF16A085),
                            ),
                            if (latestPendidikan == null)
                              InfoCard(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  child: Center(
                                    child: Text(
                                      'Belum ada data Tunjangan Pendidikan',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary(context),
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            else
                              _PendidikanDetailBlock(
                                item: latestPendidikan,
                                onDownloadPdf: _downloadPendidikanPdf,
                              ),

                            const SizedBox(height: 24),

                            // ==================================================
                            // BAGIAN 2: INSENTIF PEKERJAAN (PERIODE TERBARU)
                            // ==================================================
                            const _SectionHeader(
                              title: 'RINCIAN INSENTIF PEKERJAAN',
                              subtitle:
                                  'Ketuk kartu untuk mengunduh slip PDF resmi insentif pekerjaan',
                              icon: Icons.stars_rounded,
                              accentColor: Color(0xFF8E44AD),
                            ),
                            if (latestInsentif == null)
                              InfoCard(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  child: Center(
                                    child: Text(
                                      'Belum ada data Insentif Pekerjaan',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary(context),
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            else
                              _InsentifDetailBlock(
                                item: latestInsentif,
                                onDownloadPdf: _downloadInsentifPdf,
                              ),

                            const SizedBox(height: 26),

                            // ==================================================
                            // BAGIAN 3: TOMBOL CEK DETAIL & PERIODE SEBELUMNYA
                            // ==================================================
                            _buildCekDetailButton(
                                latestPendidikan, latestInsentif),
                            const SizedBox(height: 12),
                            PreviousPeriodButton(
                              label: 'Lihat Periode Sebelumnya',
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        _TunjanganPendidikanPreviousScreen(
                                      profileFuture: _profileFuture,
                                      pendHistory: prevPendidikan,
                                      insHistory: prevInsentif,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// ============================================================================
// HALAMAN PERIODE SEBELUMNYA (DITAMPILKAN PER PERIODE)
// ============================================================================

class _TunjanganPendidikanPreviousScreen extends StatefulWidget {
  final Future<Map<String, String>> profileFuture;
  final List<TunjanganPendidikanItem> pendHistory;
  final List<InsentifItem> insHistory;

  const _TunjanganPendidikanPreviousScreen({
    required this.profileFuture,
    required this.pendHistory,
    required this.insHistory,
  });

  @override
  State<_TunjanganPendidikanPreviousScreen> createState() =>
      _TunjanganPendidikanPreviousScreenState();
}

class _TunjanganPendidikanPreviousScreenState
    extends State<_TunjanganPendidikanPreviousScreen> {
  int _activeTab = 0; // 0 = Tunjangan Pendidikan, 1 = Insentif Pekerjaan
  int _pendIndex = 0;
  int _insIndex = 0;
  bool _isGeneratingPdf = false;

  @override
  void initState() {
    super.initState();
    if (widget.pendHistory.isEmpty && widget.insHistory.isNotEmpty) {
      _activeTab = 1;
    }
  }

  Future<void> _downloadPendidikanPdf(TunjanganPendidikanItem item) async {
    setState(() => _isGeneratingPdf = true);
    try {
      final profile = await widget.profileFuture;
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          build: (context) => _buildPendidikanPdfContent(
            item: item,
            profile: profile,
          ),
        ),
      );
      final bytes = await doc.save();
      final fileLabel = item.bulanLabel.replaceAll(' ', '_');
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'TUNJANGAN_PENDIDIKAN_$fileLabel.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF Tunjangan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Future<void> _downloadInsentifPdf(InsentifItem item) async {
    setState(() => _isGeneratingPdf = true);
    try {
      final profile = await widget.profileFuture;
      final slip = item.slip ??
          InsentifSlipDetail(
            bulanLabel: item.periode.toUpperCase(),
            nik: profile['nik'] ?? '-',
            nama: profile['nama'] ?? '-',
            golongan: profile['golongan'] ?? '-',
            unitKerja: profile['unitKerja'] ?? '-',
            jabatan: profile['jabatan'] ?? '-',
          );
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          build: (context) => _buildInsentifPdfContent(slip),
        ),
      );
      final bytes = await doc.save();
      final fileLabel =
          (item.slip?.bulanLabel ?? item.periode).replaceAll(' ', '_');
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'INSENTIF_$fileLabel.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF Insentif: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendList = widget.pendHistory;
    final insList = widget.insHistory;

    return FeatureScaffold(
      title: 'Periode Sebelumnya',
      subtitle: 'Tunjangan pendidikan & insentif periode lalu',
      icon: Icons.history_rounded,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GlassSegmentedTabBar<int>(
                    items: const [
                      (
                        value: 0,
                        label: 'Tunjangan Pendidikan',
                        icon: Icons.school_rounded,
                      ),
                      (
                        value: 1,
                        label: 'Insentif Pekerjaan',
                        icon: Icons.stars_rounded,
                      ),
                    ],
                    selectedValue: _activeTab,
                    activeColor: _activeTab == 0
                        ? const Color(0xFF16A085)
                        : const Color(0xFF8E44AD),
                    onSelected: (val) => setState(() => _activeTab = val),
                  ),
                  const SizedBox(height: 18),
                  if (_activeTab == 0) ...[
                    if (pendList.isEmpty)
                      const EmptyState(
                        icon: Icons.school_outlined,
                        message:
                            'Belum ada data tunjangan pendidikan periode sebelumnya',
                      )
                    else ...[
                      const Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 8),
                        child: GlassSectionLabel('PILIH PERIODE'),
                      ),
                      PeriodSelectorStrip(
                        labels: [for (final e in pendList) e.bulanLabel],
                        selectedIndex:
                            _pendIndex.clamp(0, pendList.length - 1),
                        accentColor: const Color(0xFF16A085),
                        onSelected: (idx) => setState(() => _pendIndex = idx),
                      ),
                      const SizedBox(height: 18),
                      _PendidikanDetailBlock(
                        item: pendList[_pendIndex.clamp(0, pendList.length - 1)],
                        onDownloadPdf: _downloadPendidikanPdf,
                      ),
                      const SizedBox(height: 22),
                      GlassPrimaryButton(
                        label: _isGeneratingPdf
                            ? 'Menyiapkan PDF...'
                            : 'Cek Detail',
                        icon: Icons.description_outlined,
                        isLoading: _isGeneratingPdf,
                        onPressed: () => _downloadPendidikanPdf(
                          pendList[_pendIndex.clamp(0, pendList.length - 1)],
                        ),
                      ),
                    ],
                  ] else ...[
                    if (insList.isEmpty)
                      const EmptyState(
                        icon: Icons.stars_outlined,
                        message:
                            'Belum ada data insentif pekerjaan periode sebelumnya',
                      )
                    else ...[
                      const Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 8),
                        child: GlassSectionLabel('PILIH PERIODE'),
                      ),
                      PeriodSelectorStrip(
                        labels: [for (final e in insList) e.periode],
                        selectedIndex: _insIndex.clamp(0, insList.length - 1),
                        accentColor: const Color(0xFF8E44AD),
                        onSelected: (idx) => setState(() => _insIndex = idx),
                      ),
                      const SizedBox(height: 18),
                      _InsentifDetailBlock(
                        item: insList[_insIndex.clamp(0, insList.length - 1)],
                        onDownloadPdf: _downloadInsentifPdf,
                      ),
                      const SizedBox(height: 22),
                      GlassPrimaryButton(
                        label: _isGeneratingPdf
                            ? 'Menyiapkan PDF...'
                            : 'Cek Detail',
                        icon: Icons.description_outlined,
                        isLoading: _isGeneratingPdf,
                        onPressed: () => _downloadInsentifPdf(
                          insList[_insIndex.clamp(0, insList.length - 1)],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
