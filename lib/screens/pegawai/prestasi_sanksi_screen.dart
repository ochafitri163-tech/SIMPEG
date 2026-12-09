import 'dart:convert';
import 'package:flutter/material.dart';
import '../../models/user_role.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';
import 'sk_sanksi_screen.dart';

class _PrestasiRow {
  final String judul;
  final String tanggal;
  final String? keterangan;
  final String? tingkat;

  const _PrestasiRow({
    required this.judul,
    required this.tanggal,
    this.keterangan,
    this.tingkat,
  });

  factory _PrestasiRow.fromMap(Map<String, dynamic> row) {
    String? rawKet = row['keterangan'] as String?;
    String? displayKet = rawKet;
    if (rawKet != null && rawKet.trim().startsWith('{')) {
      try {
        final decoded = jsonDecode(rawKet);
        if (decoded is Map) {
          displayKet = (decoded['desc'] ?? decoded['keterangan'] ?? rawKet) as String?;
        }
      } catch (_) {}
    }
    return _PrestasiRow(
      judul: (row['judul'] ?? 'Prestasi') as String,
      tanggal: (row['tanggal'] ?? '') as String,
      keterangan: displayKet,
      tingkat: row['tingkat'] as String?,
    );
  }
}

class _SanksiRow {
  final String jenisSanksi;
  final String tanggal;
  final String keterangan;
  final String tingkat;
  final bool isDariPengaduan;
  final String sumberLabel;
  final String? nomorSk;
  final String? nomorPengaduan;

  const _SanksiRow({
    required this.jenisSanksi,
    required this.tanggal,
    required this.keterangan,
    required this.tingkat,
    required this.isDariPengaduan,
    required this.sumberLabel,
    this.nomorSk,
    this.nomorPengaduan,
  });

  factory _SanksiRow.fromMap(Map<String, dynamic> row) {
    final ket = (row['keterangan'] ?? '').toString();
    final isPengaduan = row['is_dari_pengaduan'] == true ||
        row['sk_sanksi_id'] != null ||
        RegExp(r'\bPGD-\d+', caseSensitive: false).hasMatch(ket);
    return _SanksiRow(
      jenisSanksi: (row['jenis_sanksi'] ?? 'Sanksi Disiplin').toString(),
      tanggal: (row['tanggal'] ?? '-').toString(),
      keterangan: ket,
      tingkat: (row['tingkat'] ?? 'Sedang').toString(),
      isDariPengaduan: isPengaduan,
      sumberLabel: (row['sumber_label'] ??
              (isPengaduan ? 'Dari Pengaduan' : 'Di Luar Pengaduan'))
          .toString(),
      nomorSk: row['nomor_sk']?.toString(),
      nomorPengaduan: row['nomor_pengaduan']?.toString(),
    );
  }
}

Future<List<_PrestasiRow>> _fetchPrestasi(AppUser? user) async {
  try {
    final res = await ApiService.getPrestasi(nik: user?.nik);
    if (res['success'] == true && res['data'] is List) {
      return (res['data'] as List)
          .map((r) => _PrestasiRow.fromMap(Map<String, dynamic>.from(r as Map)))
          .toList();
    }
  } catch (e) {
    debugPrint('Gagal fetch prestasi via ApiService: $e');
  }
  return [];
}

Future<List<_SanksiRow>> _fetchSanksi(AppUser? user) async {
  try {
    final res = await ApiService.getSanksi(nik: user?.nik);
    if (res['success'] == true && res['data'] is List) {
      return (res['data'] as List)
          .map((r) => _SanksiRow.fromMap(Map<String, dynamic>.from(r as Map)))
          .toList();
    }
  } catch (e) {
    debugPrint('Gagal fetch sanksi via ApiService: $e');
  }
  return [];
}

/// Halaman Prestasi & Sanksi — gabungan riwayat penghargaan/prestasi dan
/// catatan sanksi/disiplin pegawai yang sedang login.
class PrestasiSanksiScreen extends StatefulWidget {
  final AppUser user;
  const PrestasiSanksiScreen({super.key, required this.user});

  @override
  State<PrestasiSanksiScreen> createState() => _PrestasiSanksiScreenState();
}

class _PrestasiSanksiScreenState extends State<PrestasiSanksiScreen> {
  int _tab = 0;
  late Future<List<_PrestasiRow>> _prestasiFuture;
  late Future<List<_SanksiRow>> _sanksiFuture;

  @override
  void initState() {
    super.initState();
    _prestasiFuture = _fetchPrestasi(widget.user);
    _sanksiFuture = _fetchSanksi(widget.user);
  }

  Future<void> _refreshPrestasi() async {
    setState(() => _prestasiFuture = _fetchPrestasi(widget.user));
    await _prestasiFuture;
  }

  Future<void> _refreshSanksi() async {
    setState(() => _sanksiFuture = _fetchSanksi(widget.user));
    await _sanksiFuture;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FeatureScaffold(
      title: 'Prestasi & Sanksi',
      subtitle: 'Riwayat penghargaan dan catatan disiplin',
      icon: Icons.workspace_premium_rounded,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
            child: GlassSegmentedTabBar<int>(
              items: const [
                (
                  value: 0,
                  label: 'Prestasi',
                  icon: Icons.emoji_events_rounded,
                ),
                (
                  value: 1,
                  label: 'Sanksi',
                  icon: Icons.warning_amber_rounded,
                ),
              ],
              selectedValue: _tab,
              onSelected: (value) => setState(() => _tab = value),
            ),
          ),
          if (_tab == 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SkSanksiScreen(user: widget.user),
                    ),
                  ),
                  icon: const Icon(Icons.gavel_rounded, size: 17),
                  label: const Text(
                    'Lihat SK Sanksi & dokumen pendukung',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark
                        ? const Color(0xFF93C5FD)
                        : FeatureScaffold.navy,
                    backgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.white.withValues(alpha: 0.65),
                    side: BorderSide(
                      color: (isDark
                              ? const Color(0xFF93C5FD)
                              : FeatureScaffold.navy)
                          .withValues(alpha: 0.35),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: _tab == 0 ? _buildPrestasi() : _buildSanksi(),
          ),
        ],
      ),
    );
  }

  Widget _buildPrestasi() {
    return FutureBuilder<List<_PrestasiRow>>(
      future: _prestasiFuture,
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
                  'Gagal memuat data prestasi: ${snapshot.error}',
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
            onRefresh: _refreshPrestasi,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: const [
                EmptyState(
                  message: 'Belum ada catatan prestasi/penghargaan',
                  icon: Icons.emoji_events_rounded,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _refreshPrestasi,
          child: ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: data.length,
            itemBuilder: (context, index) {
              final item = data[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const GlassIconBox(
                            icon: Icons.emoji_events_rounded,
                            color: Color(0xFFD97706),
                            size: 40,
                            iconSize: 20,
                            borderRadius: 12,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.judul,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                          ),
                          if (item.tingkat != null) ...[
                            const SizedBox(width: 8),
                            StatusBadge.auto(item.tingkat!),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(height: 1, color: AppColors.divider(context)),
                      const SizedBox(height: 10),
                      InfoRow(label: 'Tanggal', value: item.tanggal),
                      if (item.keterangan != null &&
                          item.keterangan!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          item.keterangan!,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSanksi() {
    return FutureBuilder<List<_SanksiRow>>(
      future: _sanksiFuture,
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
                  'Gagal memuat data sanksi: ${snapshot.error}',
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
            onRefresh: _refreshSanksi,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: const [
                EmptyState(
                  message: 'Alhamdulillah, tidak ada catatan sanksi',
                  icon: Icons.verified_rounded,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _refreshSanksi,
          child: ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: data.length,
            itemBuilder: (context, index) {
              final item = data[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const GlassIconBox(
                            icon: Icons.warning_amber_rounded,
                            color: Color(0xFFDC2626),
                            size: 40,
                            iconSize: 20,
                            borderRadius: 12,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.jenisSanksi,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge.auto(item.tingkat),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(height: 1, color: AppColors.divider(context)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge(
                            label: item.sumberLabel,
                            color: item.isDariPengaduan
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF475569),
                          ),
                          if (item.nomorSk != null &&
                              item.nomorSk!.isNotEmpty &&
                              item.nomorSk != '-')
                            StatusBadge(
                              label: 'SK: ${item.nomorSk}',
                              color: const Color(0xFF0284C7),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      InfoRow(label: 'Tanggal', value: item.tanggal),
                      const SizedBox(height: 6),
                      Text(
                        item.keterangan,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
