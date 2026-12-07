import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/user_role.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/period_helper.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';
import '../../widgets/previous_period_widgets.dart';
import 'payroll_screen.dart' show formatRupiah;

class _LemburRow {
  final String bulan;
  final num jamLembur;
  final int uangLembur;
  final String? keterangan;
  final String? tanggal;

  const _LemburRow({
    required this.bulan,
    required this.jamLembur,
    required this.uangLembur,
    this.keterangan,
    this.tanggal,
  });

  factory _LemburRow.fromMap(Map<String, dynamic> row) {
    return _LemburRow(
      bulan: (row['bulan'] ?? '-') as String,
      jamLembur: _lemburToNum(row['jam_lembur']),
      uangLembur: _lemburToInt(row['uang_lembur']),
      keterangan: row['keterangan']?.toString(),
      tanggal: row['tanggal']?.toString(),
    );
  }
}

/// Helper: konversi value ke int secara aman.
int _lemburToInt(dynamic val) {
  if (val == null) return 0;
  if (val is int) return val;
  if (val is double) return val.toInt();
  if (val is num) return val.toInt();
  if (val is String) return int.tryParse(val) ?? 0;
  return 0;
}

/// Helper: konversi value jam (bisa 9 atau 9.5) secara aman.
num _lemburToNum(dynamic val) {
  if (val == null) return 0;
  if (val is num) return val;
  if (val is String) return num.tryParse(val) ?? 0;
  return 0;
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

Future<List<_LemburRow>> _fetchLembur(AppUser? user) async {
  try {
    final res = await ApiService.getLembur(nik: user?.nik);
    if (res['success'] == true && res['data'] is List) {
      final list = res['data'] as List;
      final items = list
          .map((r) => _LemburRow.fromMap(Map<String, dynamic>.from(r as Map)))
          .toList();
      return sortByPeriodDesc(
        items,
        labelOf: (e) => e.bulan,
        dedupeByPeriod: true,
      );
    }
  } catch (e) {
    debugPrint('Gagal fetch lembur via ApiService: $e');
  }

  return [];
}

/// Halaman "Lembur" — menampilkan riwayat jam & uang lembur pegawai yang
/// sedang login serta fitur cetak slip lembur resmi PERUMDAM (PDF).
class LemburScreen extends StatefulWidget {
  final AppUser? user;
  const LemburScreen({super.key, this.user});

  @override
  State<LemburScreen> createState() => _LemburScreenState();
}

class _LemburScreenState extends State<LemburScreen> {
  late Future<List<_LemburRow>> _future;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _future = _fetchLembur(widget.user);
  }

  Future<void> _refresh() async {
    setState(() => _future = _fetchLembur(widget.user));
    await _future;
  }

  Future<void> _downloadLemburPdf(_LemburRow item) async {
    setState(() => _isGenerating = true);
    try {
      final profile = await _fetchPegawaiProfile(widget.user);
      final bytes = await _generateLemburPdf(item, profile);
      final fileLabel = item.bulan.replaceAll(' ', '_');
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'SLIP_LEMBUR_$fileLabel.pdf',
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

  Future<Uint8List> _generateLemburPdf(
    _LemburRow item,
    Map<String, String> profile,
  ) async {
    final doc = pw.Document();

    final jamDisplay = item.jamLembur % 1 == 0
        ? '${item.jamLembur.toInt()} JAM'
        : '${item.jamLembur} JAM';
    const tarifPerJam = 9375;
    final nominalTotal = item.uangLembur > 0
        ? item.uangLembur
        : (item.jamLembur * tarifPerJam).round();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        build: (context) {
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
                'DAFTAR LEMBUR BULAN : ${item.bulan.toUpperCase()}',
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
                  // Left Column (Identitas & Pendapatan Lembur)
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _pdfRowItem('NIK', profile['nik'] ?? '-',
                            isNumber: false),
                        _pdfRowItem(
                            'NAMA', (profile['nama'] ?? '-').toUpperCase(),
                            isNumber: false),
                        _pdfRowItem('GOLONGAN', profile['golongan'] ?? '-',
                            isNumber: false),
                        _pdfRowItem('UNIT KERJA',
                            (profile['unitKerja'] ?? '-').toUpperCase(),
                            isNumber: false),
                        _pdfRowItem('JABATAN',
                            (profile['jabatan'] ?? '-').toUpperCase(),
                            isNumber: false),
                        _pdfRowItem('JAM LEMBUR', jamDisplay, isNumber: false),
                        _pdfRowItem('TARIF LEMBUR / JAM', tarifPerJam),
                        _pdfRowItem('UPAH LEMBUR', nominalTotal),
                        if (item.keterangan != null &&
                            item.keterangan!.isNotEmpty)
                          _pdfRowItem('KETERANGAN', item.keterangan!,
                              isNumber: false),
                        _pdfRowItem(
                            'JUMLAH PENDAPATAN LEMBUR', nominalTotal,
                            bold: true),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 25),
                  // Right Column (Potongan & Diterima)
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.SizedBox(height: 52), // sejajar dengan JAM LEMBUR
                        _pdfRowItem('POTONGAN PAJAK PPH 21', 0,
                            labelWidth: 195),
                        _pdfRowItem('POTONGAN KAS', 0, labelWidth: 195),
                        _pdfRowItem('POTONGAN LAIN-LAIN', 0, labelWidth: 195),
                        _pdfRowItem('JUMLAH POTONGAN', 0,
                            bold: true, labelWidth: 195),
                        _pdfRowItem('JUMLAH LEMBUR DITERIMA', nominalTotal,
                            bold: true, labelWidth: 195),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 12),
              pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.Text(
                  'SLIP LEMBUR INI SUDAH DISETUJUI OLEH DIREKSI NAMUN SEGALA BENTUK PENYALAH GUNAAN SLIP BUKAN MENJADI TANGGUNG JAWAB PERUMDAM TIRTA DARMA AYU.',
                  style: pw.TextStyle(
                    fontSize: 7.5,
                    fontStyle: pw.FontStyle.italic,
                    color: PdfColors.black,
                  ),
                ),
              ),
            ],
          );
        },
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

  Widget _buildCekDetailButton(_LemburRow item) {
    return GlassPrimaryButton(
      label: _isGenerating ? 'Menyiapkan PDF...' : 'Cek Detail',
      icon: Icons.description_outlined,
      isLoading: _isGenerating,
      onPressed: () => _downloadLemburPdf(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FeatureScaffold(
      title: 'Lembur',
      subtitle: 'Riwayat jam & uang lembur',
      icon: Icons.access_time_filled_rounded,
      child: FutureBuilder<List<_LemburRow>>(
        future: _future,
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
                    'Gagal memuat data lembur: ${snapshot.error}',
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
                    icon: Icons.access_time_rounded,
                    message: 'Belum ada data lembur',
                  ),
                ],
              ),
            );
          }

          final terbaru = data.first;
          final riwayatSebelumnya =
              data.length > 1 ? data.sublist(1) : <_LemburRow>[];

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
                        _LemburPeriodCard(
                          item: terbaru,
                          selected: true,
                          onTap: () => _downloadLemburPdf(terbaru),
                        ),
                        const SizedBox(height: 20),
                        _buildCekDetailButton(terbaru),
                        const SizedBox(height: 12),
                        PreviousPeriodButton(
                          label: 'Lihat Periode Sebelumnya',
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => _LemburPreviousScreen(
                                  riwayat: riwayatSebelumnya,
                                  onDownloadPdf: _downloadLemburPdf,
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
            ),
          );
        },
      ),
    );
  }
}

class _LemburPeriodCard extends StatelessWidget {
  final _LemburRow item;
  final bool selected;
  final VoidCallback onTap;

  const _LemburPeriodCard({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: GlassSurface(
        padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
        borderRadius: 18,
        tintColor: selected ? FeatureScaffold.accent : null,
        borderColor: selected
            ? FeatureScaffold.accent.withValues(alpha: 0.65)
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    FeatureScaffold.accent,
                    FeatureScaffold.navy,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.24),
                ),
              ),
              child: const Icon(
                Icons.access_time_filled_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: GlassTrailingRow(
                gap: 10,
                maxTrailingFraction: 0.42,
                leading: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.bulan,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: FeatureScaffold.accent
                              .withValues(alpha: isDark ? 0.18 : 0.10),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: FeatureScaffold.accent
                                .withValues(alpha: isDark ? 0.34 : 0.24),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.access_time_filled_rounded,
                              size: 12,
                              color: isDark
                                  ? const Color(0xFF38BDF8)
                                  : FeatureScaffold.accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${item.jamLembur % 1 == 0 ? item.jamLembur.toInt() : item.jamLembur} jam',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFF38BDF8)
                                    : FeatureScaffold.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (item.keterangan != null &&
                        item.keterangan!.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        item.keterangan!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                    const SizedBox(height: 3),
                    Text(
                      'Ketuk untuk unduh slip PDF',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),
                trailing: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Uang Lembur',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      formatRupiah(item.uangLembur),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? const Color(0xFF93C5FD)
                            : FeatureScaffold.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LemburPreviousScreen extends StatefulWidget {
  final List<_LemburRow> riwayat;
  final Future<void> Function(_LemburRow item) onDownloadPdf;

  const _LemburPreviousScreen({
    required this.riwayat,
    required this.onDownloadPdf,
  });

  @override
  State<_LemburPreviousScreen> createState() => _LemburPreviousScreenState();
}

class _LemburPreviousScreenState extends State<_LemburPreviousScreen> {
  int _selectedIndex = 0;
  bool _isGenerating = false;

  Future<void> _handleDownload(_LemburRow item) async {
    setState(() => _isGenerating = true);
    try {
      await widget.onDownloadPdf(item);
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.riwayat;
    return FeatureScaffold(
      title: 'Lembur Periode Sebelumnya',
      subtitle: 'Tinjau jam & uang lembur periode lalu',
      icon: Icons.history_rounded,
      child: list.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: EmptyState(
                icon: Icons.access_time_rounded,
                message: 'Belum ada data lembur periode sebelumnya',
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Builder(
                      builder: (context) {
                        final selected =
                            list[_selectedIndex.clamp(0, list.length - 1)];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(left: 4, bottom: 8),
                              child: GlassSectionLabel('PILIH PERIODE'),
                            ),
                            PeriodSelectorStrip(
                              labels: [for (final e in list) e.bulan],
                              selectedIndex:
                                  _selectedIndex.clamp(0, list.length - 1),
                              onSelected: (idx) =>
                                  setState(() => _selectedIndex = idx),
                            ),
                            const SizedBox(height: 18),
                            _LemburPeriodCard(
                              item: selected,
                              selected: true,
                              onTap: () => _handleDownload(selected),
                            ),
                            const SizedBox(height: 22),
                            GlassPrimaryButton(
                              label: _isGenerating
                                  ? 'Menyiapkan PDF...'
                                  : 'Cek Detail',
                              icon: Icons.description_outlined,
                              isLoading: _isGenerating,
                              onPressed: () => _handleDownload(selected),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

