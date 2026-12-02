import 'dart:convert';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/user_role.dart';
import '../../theme/app_colors.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';
import 'payroll_screen.dart' show formatRupiah;

/// Model data untuk satu item riwayat prestasi pegawai
class _PrestasiRow {
  final int id;
  final String judul;
  final String tanggal;
  final String keterangan;
  final String tingkat;
  final int? jamLembur;
  final int? nominalLembur;
  final String? absensi;
  final String? karya;

  const _PrestasiRow({
    required this.id,
    required this.judul,
    required this.tanggal,
    required this.keterangan,
    required this.tingkat,
    this.jamLembur,
    this.nominalLembur,
    this.absensi,
    this.karya,
  });

  factory _PrestasiRow.fromMap(Map<String, dynamic> row) {
    int? parseNum(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toInt();
      return int.tryParse(v.toString());
    }

    String cleanKeterangan = (row['keterangan_bersih'] ?? row['keterangan'] ?? '-').toString();
    int? jam;
    int? nominal;
    String? abs;
    String? kr;

    final rawKet = (row['keterangan'] ?? '').toString().trim();
    if (rawKet.startsWith('{')) {
      try {
        final decoded = jsonDecode(rawKet);
        if (decoded is Map) {
          if (decoded['desc'] != null && decoded['desc'].toString().isNotEmpty) {
            cleanKeterangan = decoded['desc'].toString();
          }
          jam = parseNum(decoded['jam_lembur']);
          nominal = parseNum(decoded['nominal_lembur']);
          abs = decoded['absensi']?.toString();
          kr = decoded['karya']?.toString();
        }
      } catch (_) {}
    }

    if (row['meta'] is Map) {
      final meta = row['meta'] as Map;
      jam = parseNum(meta['jam_lembur']) ?? jam;
      nominal = parseNum(meta['nominal_lembur']) ?? nominal;
      abs = meta['absensi']?.toString() ?? abs;
      kr = meta['karya']?.toString() ?? kr;
    }

    final rawTingkat = (row['tingkat'] ?? '').toString().trim();
    String formattedTingkat = rawTingkat;
    if (formattedTingkat.isEmpty) {
      formattedTingkat = 'Prestasi';
    } else if (int.tryParse(formattedTingkat) != null) {
      formattedTingkat = 'Nilai $formattedTingkat';
    }

    return _PrestasiRow(
      id: int.tryParse(row['id']?.toString() ?? '0') ?? 0,
      judul: (row['judul'] ?? kr ?? 'Prestasi Kerja').toString(),
      tanggal: (row['tanggal'] ?? '-').toString(),
      keterangan: cleanKeterangan,
      tingkat: formattedTingkat,
      jamLembur: jam,
      nominalLembur: nominal,
      absensi: abs,
      karya: kr,
    );
  }
}

Future<List<_PrestasiRow>> _fetchPrestasi(AppUser? user) async {
  try {
    final res = await ApiService.getPrestasi(nik: user?.nik);
    if (res['success'] == true && res['data'] is List) {
      final list = res['data'] as List;
      return list
          .map((r) => _PrestasiRow.fromMap(Map<String, dynamic>.from(r as Map)))
          .toList();
    }
  } catch (e) {
    debugPrint('Error fetch prestasi: $e');
  }
  return [];
}

/// Halaman "Prestasi Pegawai" — menampilkan riwayat prestasi, penghargaan,
/// dan karya kerja pegawai yang tersinkronisasi dari SIMPEG Web.
class PrestasiScreen extends StatefulWidget {
  final AppUser? user;
  const PrestasiScreen({super.key, this.user});

  @override
  State<PrestasiScreen> createState() => _PrestasiScreenState();
}

class _PrestasiScreenState extends State<PrestasiScreen> {
  late Future<List<_PrestasiRow>> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetchPrestasi(widget.user);
  }

  Future<void> _refresh() async {
    setState(() => _future = _fetchPrestasi(widget.user));
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return FeatureScaffold(
      title: 'Prestasi Pegawai',
      subtitle: widget.user != null
          ? 'Riwayat penghargaan & prestasi kerja ${widget.user!.name}'
          : 'Riwayat prestasi & penghargaan kerja',
      icon: Icons.emoji_events_rounded,
      child: FutureBuilder<List<_PrestasiRow>>(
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
                    'Gagal memuat prestasi: ${snapshot.error}',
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
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  EmptyState(
                    icon: Icons.emoji_events_outlined,
                    message: 'Belum ada data prestasi kerja.',
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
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
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const GlassIconBox(
                              icon: Icons.emoji_events_rounded,
                              color: Color(0xFFD97706),
                              size: 44,
                              iconSize: 22,
                              borderRadius: 12,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.judul,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary(context),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    item.tanggal,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary(context),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(
                              label: item.tingkat,
                              color: const Color(0xFFD97706),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Divider(height: 1, color: AppColors.divider(context)),
                        const SizedBox(height: 10),
                        InfoRow(label: 'Keterangan', value: item.keterangan),
                        if (item.jamLembur != null && item.jamLembur! > 0)
                          InfoRow(
                            label: 'Lembur Dicatat',
                            value: '${item.jamLembur} jam (Rp ${formatRupiah(item.nominalLembur ?? 0)})',
                            bold: true,
                          ),
                        if (item.absensi != null && item.absensi!.isNotEmpty)
                          InfoRow(
                            label: 'Kehadiran',
                            value: '${item.absensi} hari',
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
