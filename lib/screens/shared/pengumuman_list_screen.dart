import 'package:flutter/material.dart';
import '../../models/pengaduan_model.dart' show formatTanggalJam;
import '../../models/pengumuman_model.dart';
import '../../models/user_role.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/lampiran_helper.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';
import '../../widgets/pengumuman_card.dart';

/// Halaman riwayat "Berita Pengumuman" — dapat diakses seluruh role
/// (Pegawai, Kadiv, KSPI, TPDPK, Direktur). Menampilkan pengumuman dalam
/// gaya frosted glassmorphism dengan tata letak daftar berita: kotak gambar
/// lampiran pengumuman di kiri serta judul & tanggal/jam di sampingnya.
class PengumumanListScreen extends StatefulWidget {
  final UserRole role;
  final Pengumuman? initialPengumuman;
  final int? initialPengumumanId;

  const PengumumanListScreen({
    super.key,
    required this.role,
    this.initialPengumuman,
    this.initialPengumumanId,
  });

  @override
  State<PengumumanListScreen> createState() => _PengumumanListScreenState();
}

class _PengumumanListScreenState extends State<PengumumanListScreen> {
  static const Color _accent = Color(0xFF0284C7);
  static const Color _accentDarkIcon = Color(0xFF38BDF8);
  static const Color _danger = Color(0xFFEF4444);

  late Future<_DataRiwayat> _future;
  final TextEditingController _cariController = TextEditingController();
  final FocusNode _cariFocus = FocusNode();
  String _kueri = '';

  @override
  void initState() {
    super.initState();
    _future = _muat();
    _cariFocus.addListener(_onSearchFocusChanged);

    if (widget.initialPengumuman != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          showPengumumanDetail(context, widget.initialPengumuman!);
        }
      });
    } else if (widget.initialPengumumanId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final p = await PengumumanService.ambilById(widget.initialPengumumanId!);
        if (p != null && mounted) {
          showPengumumanDetail(context, p);
        }
      });
    }
  }

  void _onSearchFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cariFocus.removeListener(_onSearchFocusChanged);
    _cariController.dispose();
    _cariFocus.dispose();
    super.dispose();
  }

  Future<_DataRiwayat> _muat() async {
    final semua = await PengumumanService.semua();
    final dibaca = await PengumumanService.idSudahDibaca();
    final terlihat = semua.where((p) => p.untukRole(widget.role)).toList();
    return _DataRiwayat(items: terlihat, dibaca: dibaca);
  }

  Future<void> _refresh() async {
    setState(() => _future = _muat());
    await _future;
  }

  /// Mengecek apakah lampiran pengumuman berupa berkas gambar (berdasarkan
  /// ekstensi nama file / URL atau header data:image/).
  bool _lampiranAdalahGambar(Pengumuman p) {
    if (!p.adaLampiran) return false;
    final url = p.lampiranUrl ?? '';
    if (url.trim().toLowerCase().startsWith('data:image/')) return true;
    final sumber = p.lampiranNama ?? url;
    return RegExp(r'\.(png|jpe?g|webp|gif|heic)(\?.*)?$', caseSensitive: false)
        .hasMatch(sumber);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FeatureScaffold(
      title: 'Berita Pengumuman',
      subtitle: 'Riwayat pengumuman PERUMDAM Tirta Darma Ayu',
      icon: Icons.campaign_rounded,
      child: Column(
        children: [
          _buildSearchBar(isDark),
          Expanded(
            child: FutureBuilder<_DataRiwayat>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildLoading(isDark);
                }
                if (snapshot.hasError) {
                  return _buildError(isDark, snapshot.error.toString());
                }

                final data = snapshot.data ??
                    const _DataRiwayat(items: [], dibaca: {});
                final items = _kueri.isEmpty
                    ? data.items
                    : data.items
                        .where((p) => p.judul.toLowerCase().contains(_kueri))
                        .toList();

                if (items.isEmpty) {
                  return RefreshIndicator(
                    color: _accent,
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 760),
                            child: GlassSurface(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 32,
                              ),
                              child: EmptyState(
                                icon: Icons.campaign_outlined,
                                message: _kueri.isEmpty
                                    ? 'Belum ada pengumuman.'
                                    : 'Tidak ada pengumuman berjudul "$_kueri".',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  color: _accent,
                  onRefresh: _refresh,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final p = items[i];
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: _AnimatedEntry(
                            index: i,
                            child: _buildItem(
                              context,
                              p,
                              isDark,
                              !data.dibaca.contains(p.id),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(bool isDark) {
    final hintColor = AppColors.textSecondary(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: GlassSurface(
            borderRadius: 16,
            padding: EdgeInsets.zero,
            tintColor: _cariFocus.hasFocus ? _accent : null,
            borderColor: _cariFocus.hasFocus
                ? (isDark ? _accentDarkIcon : _accent).withValues(alpha: 0.55)
                : null,
            child: TextField(
              controller: _cariController,
              focusNode: _cariFocus,
              onChanged: (v) => setState(() => _kueri = v.trim().toLowerCase()),
              onTapOutside: (_) => _cariFocus.unfocus(),
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.textPrimary(context),
              ),
              decoration: InputDecoration(
                hintText: 'Cari berdasarkan judul…',
                hintStyle: TextStyle(
                  fontSize: 13.5,
                  color: hintColor,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: _cariFocus.hasFocus
                      ? (isDark ? _accentDarkIcon : _accent)
                      : hintColor,
                ),
                suffixIcon: _kueri.isEmpty
                    ? null
                    : IconButton(
                        splashRadius: 18,
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: hintColor,
                        ),
                        onPressed: () {
                          _cariController.clear();
                          setState(() => _kueri = '');
                        },
                      ),
                isDense: true,
                filled: true,
                fillColor: Colors.transparent,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoading(bool isDark) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      children: List.generate(
        4,
        (i) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: _SkeletonCard(isDark: isDark),
          ),
        ),
      ),
    );
  }

  Widget _buildError(bool isDark, String message) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: GlassSurface(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: _danger.withValues(alpha: isDark ? 0.20 : 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                _danger.withValues(alpha: isDark ? 0.38 : 0.24),
                          ),
                        ),
                        child: const Icon(
                          Icons.wifi_off_rounded,
                          color: _danger,
                          size: 25,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Gagal memuat pengumuman',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary(context),
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      OutlinedButton.icon(
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        label: const Text('Coba Lagi'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark ? _accentDarkIcon : _accent,
                          side: BorderSide(
                            color: isDark ? _accentDarkIcon : _accent,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 11,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildItem(
    BuildContext context,
    Pengumuman p,
    bool isDark,
    bool belumDibaca,
  ) {
    final bool adaGambar = _lampiranAdalahGambar(p);
    final Color textColor = AppColors.textPrimary(context);
    final Color subColor = AppColors.textSecondary(context);
    final Color accentFg = isDark ? _accentDarkIcon : _accent;

    return GlassSurface(
      margin: const EdgeInsets.only(bottom: 12),
      borderRadius: 18,
      padding: EdgeInsets.zero,
      tintColor: p.isPenting
          ? _danger
          : (belumDibaca ? _accent : null),
      borderColor: p.isPenting
          ? _danger.withValues(alpha: isDark ? 0.38 : 0.26)
          : (belumDibaca
              ? _accent.withValues(alpha: isDark ? 0.42 : 0.28)
              : null),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          splashColor: _accent.withValues(alpha: 0.08),
          highlightColor: _accent.withValues(alpha: 0.04),
          onTap: () async {
            await showPengumumanDetail(context, p);
            _refresh();
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool isNarrow = constraints.maxWidth < 310;
                final double thumbWidth = isNarrow ? 92 : 114;
                final double thumbHeight = isNarrow ? 68 : 82;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _PengumumanImageBox(
                      pengumuman: p,
                      adaGambar: adaGambar,
                      isDark: isDark,
                      width: thumbWidth,
                      height: thumbHeight,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _typeBadge(p.isPenting, isDark),
                              if (belumDibaca) _baruBadge(isDark),
                              if (!p.sedangTayang) _nonaktifBadge(isDark),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            p.judul,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              height: 1.28,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 13.5,
                                color: accentFg,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  formatTanggalJam(p.tanggalTayang),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: subColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (p.adaLampiran && !adaGambar) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.attach_file_rounded,
                                  size: 13.5,
                                  color: subColor,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeBadge(bool penting, bool isDark) {
    final Color color = penting
        ? (isDark ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626))
        : (isDark ? _accentDarkIcon : _accent);
    final Color baseColor = penting ? _danger : _accent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: isDark ? 0.22 : 0.11),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: baseColor.withValues(alpha: isDark ? 0.36 : 0.20),
          width: 0.8,
        ),
      ),
      child: Text(
        penting ? 'PENTING' : 'INFO',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.35,
          color: color,
        ),
      ),
    );
  }

  Widget _baruBadge(bool isDark) {
    final Color fg = isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: const Color(0xFF0EA5E9).withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: const Color(0xFF0EA5E9).withValues(alpha: isDark ? 0.38 : 0.24),
          width: 0.8,
        ),
      ),
      child: Text(
        'Baru',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }

  Widget _nonaktifBadge(bool isDark) {
    final Color muted =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: muted.withValues(alpha: isDark ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        'Nonaktif',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: muted,
        ),
      ),
    );
  }
}

/// Kotak gambar di sisi kiri kartu daftar berita pengumuman:
/// menampilkan foto lampiran asli pengumuman bila tersedia (baik URI `data:`
/// maupun URL HTTP/storage), atau kotak kaca frosted dengan ikon saat tidak
/// ada lampiran foto.
class _PengumumanImageBox extends StatelessWidget {
  final Pengumuman pengumuman;
  final bool adaGambar;
  final bool isDark;
  final double width;
  final double height;

  const _PengumumanImageBox({
    required this.pengumuman,
    required this.adaGambar,
    required this.isDark,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(13);
    final Color tint = pengumuman.isPenting
        ? const Color(0xFFEF4444)
        : const Color(0xFF0284C7);
    final Color borderColor = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.white.withValues(alpha: 0.85);

    if (!adaGambar) {
      return _buildPlaceholderBox(radius, tint, borderColor);
    }

    final rawUrl = pengumuman.lampiranUrlLengkap ?? pengumuman.lampiranUrl ?? '';
    final decoded = LampiranHelper.tryDecodeDataUri(rawUrl);
    final resolvedUrl = ApiService.resolveUrl(rawUrl) ?? rawUrl;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF0D2C6E))
                .withValues(alpha: isDark ? 0.28 : 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: decoded != null
            ? Image.memory(
                decoded.bytes,
                width: width,
                height: height,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    _buildFallbackGraphic(tint),
              )
            : Image.network(
                resolvedUrl,
                width: width,
                height: height,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return _buildLoadingGraphic(tint);
                },
                errorBuilder: (_, __, ___) =>
                    _buildFallbackGraphic(tint),
              ),
      ),
    );
  }

  Widget _buildPlaceholderBox(
    BorderRadius radius,
    Color tint,
    Color borderColor,
  ) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  tint.withValues(alpha: 0.24),
                  const Color(0xFF172236).withValues(alpha: 0.86),
                ]
              : [
                  tint.withValues(alpha: 0.13),
                  const Color(0xFFE0F2FE).withValues(alpha: 0.78),
                ],
        ),
        border: Border.all(
          color: tint.withValues(alpha: isDark ? 0.34 : 0.24),
          width: 1,
        ),
      ),
      child: _buildFallbackGraphic(tint, isDocument: pengumuman.adaLampiran),
    );
  }

  Widget _buildLoadingGraphic(Color tint) {
    return Container(
      color: isDark
          ? const Color(0xFF172236)
          : const Color(0xFFEAF3FC),
      child: Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: isDark ? const Color(0xFF38BDF8) : tint,
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackGraphic(Color tint, {bool isDocument = false}) {
    final IconData icon = isDocument
        ? Icons.description_rounded
        : (pengumuman.isPenting
            ? Icons.notifications_active_rounded
            : Icons.campaign_rounded);
    final Color iconColor =
        isDark ? (pengumuman.isPenting ? const Color(0xFFFCA5A5) : const Color(0xFF38BDF8)) : tint;

    return Container(
      color: Colors.transparent,
      child: Center(
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: isDark ? 0.22 : 0.14),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: iconColor.withValues(alpha: isDark ? 0.36 : 0.24),
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}

/// Membungkus setiap item list dengan animasi masuk (fade + slide) yang
/// tertunda sesuai index.
class _AnimatedEntry extends StatelessWidget {
  final int index;
  final Widget child;
  const _AnimatedEntry({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final delay = (index.clamp(0, 8)) * 45;
    return TweenAnimationBuilder<double>(
      key: ValueKey('entry_$index'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value.clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 12),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Kartu placeholder bergaya frosted glass yang mengikuti tata letak horizontal
/// daftar berita (kotak gambar kiri + teks kanan).
class _SkeletonCard extends StatefulWidget {
  final bool isDark;
  const _SkeletonCard({required this.isDark});

  @override
  State<_SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<_SkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFCBD5E1).withValues(alpha: 0.45);
    final highlight = widget.isDark
        ? Colors.white.withValues(alpha: 0.16)
        : const Color(0xFFE2E8F0).withValues(alpha: 0.85);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        Color c(Color a, Color b) => Color.lerp(a, b, t)!;

        return GlassSurface(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          borderRadius: 18,
          child: Row(
            children: [
              Container(
                width: 114,
                height: 82,
                decoration: BoxDecoration(
                  color: c(base, highlight),
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 16,
                      width: 52,
                      decoration: BoxDecoration(
                        color: c(base, highlight),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 13,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: c(base, highlight),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 13,
                      width: 170,
                      decoration: BoxDecoration(
                        color: c(base, highlight),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 11,
                      width: 110,
                      decoration: BoxDecoration(
                        color: c(base, highlight),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DataRiwayat {
  final List<Pengumuman> items;
  final Set<int> dibaca;
  const _DataRiwayat({required this.items, required this.dibaca});
}
