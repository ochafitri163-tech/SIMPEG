import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../theme/app_colors.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';

/// Halaman "Tentang Aplikasi" — versi & build diambil otomatis dari
/// `package_info_plus`.
class TentangAplikasiScreen extends StatefulWidget {
  const TentangAplikasiScreen({super.key});

  @override
  State<TentangAplikasiScreen> createState() => _TentangAplikasiScreenState();
}

class _TentangAplikasiScreenState extends State<TentangAplikasiScreen> {
  PackageInfo? _info;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then(
      (info) {
        if (mounted) setState(() => _info = info);
      },
      onError: (_) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FeatureScaffold(
      title: 'Tentang Aplikasi',
      subtitle: 'Informasi versi & pengembang',
      icon: Icons.info_outline_rounded,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InfoCard(
                    child: Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : Colors.white.withValues(alpha: 0.90),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.18)
                                  : Colors.white,
                            ),
                          ),
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.water_drop_rounded,
                              color: FeatureScaffold.accent,
                              size: 30,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SIMPEG Mobile',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary(context),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _info == null
                                    ? 'Memuat versi...'
                                    : 'Versi ${_info!.version} (build ${_info!.buildNumber})',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  InfoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const GlassIconBox(
                              icon: Icons.info_outline_rounded,
                              color: FeatureScaffold.accent,
                              size: 30,
                              iconSize: 16,
                              borderRadius: 9,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Tentang SIMPEG Mobile',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'SIMPEG Mobile adalah aplikasi kepegawaian resmi PERUMDAM '
                          'Tirta Darma Ayu Kabupaten Indramayu. Aplikasi ini '
                          'memudahkan pegawai untuk mengakses data absensi, payroll, '
                          'THR, insentif, riwayat kepegawaian, hingga pengaduan — '
                          'langsung dari genggaman.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.55,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  InfoCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _row(context, 'Pengembang',
                            'IT PERUMDAM Tirta Darma Ayu'),
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: AppColors.divider(context),
                        ),
                        _row(context, 'Kontak Dukungan',
                            'it@pdamindramayu.co.id'),
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: AppColors.divider(context),
                        ),
                        _row(context, 'Website Resmi',
                            'www.pdamindramayu.co.id'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: Text(
                      '© ${DateTime.now().year} PERUMDAM Tirta Darma Ayu',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary(context),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}