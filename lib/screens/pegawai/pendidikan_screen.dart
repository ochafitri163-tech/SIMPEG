import 'package:flutter/material.dart';
import '../../services/api_service.dart';

import '../../models/pegawai_data.dart';
import '../../models/user_role.dart';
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

/// Halaman Pendidikan — menampilkan riwayat jenjang pendidikan pegawai.
class PendidikanScreen extends StatefulWidget {
  final AppUser? user;
  const PendidikanScreen({super.key, this.user});

  @override
  State<PendidikanScreen> createState() => _PendidikanScreenState();
}

class _PendidikanScreenState extends State<PendidikanScreen> {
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
                  if (i < data.length - 1) const SizedBox(height: 14),
                ],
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
}