import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/user_role.dart';
import '../../theme/app_colors.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';

class _KeluargaRow {
  final int? id;
  final String nama;
  final String hubungan;
  final String tanggalLahir;
  final String pekerjaan;

  const _KeluargaRow({
    this.id,
    required this.nama,
    required this.hubungan,
    required this.tanggalLahir,
    required this.pekerjaan,
  });

  factory _KeluargaRow.fromMap(Map<String, dynamic> row) {
    return _KeluargaRow(
      id: row['id'] != null ? int.tryParse(row['id'].toString()) : null,
      nama: (row['nama'] ?? '') as String,
      hubungan: (row['hubungan'] ?? '') as String,
      tanggalLahir: (row['tanggal_lahir'] ?? row['tgl_lahir'] ?? '-') as String,
      pekerjaan: (row['pekerjaan'] ?? row['keterangan'] ?? '-') as String,
    );
  }
}

Future<List<_KeluargaRow>> _fetchKeluarga(AppUser? user) async {
  try {
    final res = await ApiService.getProfile();
    if (res['success'] == true && res['data'] != null && res['data']['keluarga'] is List) {
      final list = res['data']['keluarga'] as List;
      return list.map((r) => _KeluargaRow.fromMap(Map<String, dynamic>.from(r as Map))).toList();
    }
  } catch (e) {
    debugPrint('Error fetch keluarga: $e');
  }
  return [];
}

/// Halaman "Data Keluarga" — menampilkan daftar anggota keluarga pegawai
/// yang sedang login, diambil dari Supabase (read-only, dikelola SDM via Web).
class KeluargaScreen extends StatefulWidget {
  final AppUser? user;
  const KeluargaScreen({super.key, this.user});

  @override
  State<KeluargaScreen> createState() => _KeluargaScreenState();
}

class _KeluargaScreenState extends State<KeluargaScreen> {
  late Future<List<_KeluargaRow>> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetchKeluarga(widget.user);
  }

  Future<void> _refresh() async {
    setState(() => _future = _fetchKeluarga(widget.user));
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return FeatureScaffold(
      title: 'Data Keluarga',
      subtitle: 'Daftar anggota keluarga pegawai',
      icon: Icons.family_restroom_rounded,
      child: FutureBuilder<List<_KeluargaRow>>(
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
                    'Gagal memuat data keluarga: ${snapshot.error}',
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
                  EmptyState(message: 'Belum ada data keluarga'),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: data.length,
              itemBuilder: (context, index) {
                final item = data[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: InfoCard(
                    child: Row(
                      children: [
                        const GlassIconBox(
                          icon: Icons.person_rounded,
                          color: Color(0xFF8E44AD),
                          size: 44,
                          iconSize: 22,
                          borderRadius: 14,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.nama,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary(context),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusBadge(
                                    label: item.hubungan,
                                    color: const Color(0xFF8E44AD),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Lahir: ${item.tanggalLahir}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Pekerjaan: ${item.pekerjaan}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary(context),
                                ),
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
          );
        },
      ),
    );
  }
}
