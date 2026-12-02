import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/pengaduan_model.dart' show formatTanggalJam;
import '../models/pengumuman_model.dart';
import '../models/user_role.dart';

const Color _navy = Color(0xFF0D2C6E);
const Color _accent = Color(0xFF2E86AB);

/// Widget bantu untuk animasi masuk bertahap (staggered fade + slide-up).
/// Dipakai agar elemen-elemen pop-up (badge, judul, ringkasan, tombol)
/// muncul satu demi satu, bukan sekaligus, memberi kesan lebih hidup.
class _StaggerIn extends StatefulWidget {
  final Widget child;
  final int index;
  const _StaggerIn({
    required this.child,
    this.index = 0,
  });

  @override
  State<_StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<_StaggerIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 380));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    Future.delayed(const Duration(milliseconds: 70) * widget.index, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

/// Mengecek apakah lampiran pengumuman berupa berkas gambar (berdasarkan
/// ekstensi nama file / URL), sehingga bisa ditampilkan sebagai banner foto
/// alih-alih tautan unduhan biasa.
bool _lampiranAdalahGambar(Pengumuman p) {
  if (!p.adaLampiran) return false;
  final sumber = p.lampiranNama ?? p.lampiranUrl ?? '';
  return RegExp(r'\.(png|jpe?g|webp|gif|heic)(\?.*)?$', caseSensitive: false)
      .hasMatch(sumber);
}

/// Menampilkan gambar penuh layar dengan dukungan pinch-to-zoom, dibuka
/// dengan menekan banner lampiran pada detail pengumuman.
Future<void> _bukaGambarPenuh(BuildContext context, String url) {
  return Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      pageBuilder: (context, animation, __) {
        return FadeTransition(
          opacity: animation,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 5,
                    child: Center(
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(
                                color: Colors.white70),
                          );
                        },
                        errorBuilder: (context, error, stack) => const Center(
                          child: Icon(Icons.broken_image_rounded,
                              color: Colors.white54, size: 48),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: SafeArea(
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded,
                            color: Colors.white, size: 22),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Modal/pop-up detail pengumuman bergaya frosted glassmorphism:
/// lembaran kaca transparan dengan handle geser, badge PENTING/INFO,
/// chip tanggal frosted, tombol tutup, kartu baca kaca, serta lampiran.
/// Membuka detail sekaligus menandai pengumuman sebagai sudah dibaca.
Future<void> showPengumumanDetail(BuildContext context, Pengumuman p) async {
  // Berlaku untuk seluruh role karena semua dashboard memakai fungsi bersama ini.
  PengumumanService.tandaiDibaca(p.id).catchError((_) {});

  final bool isDark = Theme.of(context).brightness == Brightness.dark;
  final bool adaGambar = _lampiranAdalahGambar(p);
  final bool penting = p.isPenting;
  final String isiTampil = p.isi.trim().isNotEmpty ? p.isi : p.ringkasan;

  final Color textColor = isDark ? Colors.white : const Color(0xFF0F172A);
  final Color subColor =
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
  final Color bodyTextColor =
      isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155);
  final Color glassFill = isDark
      ? Colors.white.withValues(alpha: 0.07)
      : Colors.white.withValues(alpha: 0.62);
  final Color glassBorder = isDark
      ? Colors.white.withValues(alpha: 0.13)
      : Colors.white.withValues(alpha: 0.90);
  const double sheetRadius = 28;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: false,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xFF061124).withValues(alpha: 0.44),
    builder: (sheetContext) {
      return DraggableScrollableSheet(
        initialChildSize: 0.62,
        minChildSize: 0.45,
        maxChildSize: 0.94,
        expand: false,
        snap: true,
        snapSizes: const [0.62, 0.94],
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(sheetRadius),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.44 : 0.16),
                  blurRadius: 30,
                  offset: const Offset(0, -10),
                ),
                BoxShadow(
                  color: (penting ? const Color(0xFFDC2626) : _navy)
                      .withValues(alpha: 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(sheetRadius),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: CustomPaint(
                  foregroundPainter: _FrostedGlassEdgePainter(
                    radius: sheetRadius,
                    isDark: isDark,
                    topCornersOnly: true,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(sheetRadius),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? [
                                const Color(0xFF162033).withValues(alpha: 0.86),
                                const Color(0xFF0F172A).withValues(alpha: 0.80),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.86),
                                const Color(0xFFF0F9FF).withValues(alpha: 0.76),
                                Colors.white.withValues(alpha: 0.84),
                              ],
                      ),
                    ),
                    child: CustomScrollView(
                      controller: scrollController,
                      physics: const ClampingScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Center(
                                child: Container(
                                  width: 40,
                                  height: 4.5,
                                  margin:
                                      const EdgeInsets.only(top: 10, bottom: 14),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.24)
                                        : const Color(0xFF94A3B8)
                                            .withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 0, 20, 14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          _StatusChipBadge(
                                            penting: penting,
                                            isDark: isDark,
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? Colors.white
                                                      .withValues(alpha: 0.08)
                                                  : const Color(0xFFE0F2FE)
                                                      .withValues(alpha: 0.70),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: isDark
                                                    ? Colors.white
                                                        .withValues(alpha: 0.14)
                                                    : const Color(0xFFBAE6FD)
                                                        .withValues(alpha: 0.85),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.calendar_today_rounded,
                                                  color: isDark
                                                      ? const Color(0xFF38BDF8)
                                                      : const Color(0xFF0284C7),
                                                  size: 13,
                                                ),
                                                const SizedBox(width: 6),
                                                Flexible(
                                                  child: Text(
                                                    formatTanggalJam(
                                                        p.tanggalTayang),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      color: isDark
                                                          ? const Color(
                                                              0xFF7DD3FC)
                                                          : const Color(
                                                              0xFF0369A1),
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _TapScale(
                                      onTap: () =>
                                          Navigator.of(sheetContext).pop(),
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: glassFill,
                                          shape: BoxShape.circle,
                                          border:
                                              Border.all(color: glassBorder),
                                          boxShadow: isDark
                                              ? null
                                              : [
                                                  BoxShadow(
                                                    color: _navy.withValues(
                                                        alpha: 0.06),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                        ),
                                        child: Icon(
                                          Icons.close_rounded,
                                          color: isDark
                                              ? Colors.white
                                              : const Color(0xFF334155),
                                          size: 17,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            0,
                            20,
                            24 + MediaQuery.paddingOf(sheetContext).bottom,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate.fixed([
                              if (adaGambar) ...[
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: glassBorder,
                                      width: 1.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                            alpha: isDark ? 0.30 : 0.10),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Hero(
                                    tag: 'pengumuman-image-${p.id}',
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () => _bukaGambarPenuh(
                                          context,
                                          p.lampiranUrlLengkap ??
                                              p.lampiranUrl!,
                                        ),
                                        borderRadius: BorderRadius.circular(17),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(17),
                                          child: AspectRatio(
                                            aspectRatio: 16 / 10,
                                            child: Image.network(
                                              p.lampiranUrlLengkap ??
                                                  p.lampiranUrl!,
                                              width: double.infinity,
                                              fit: BoxFit.cover,
                                              loadingBuilder:
                                                  (context, child, progress) {
                                                if (progress == null) {
                                                  return child;
                                                }
                                                return ColoredBox(
                                                  color: glassFill,
                                                  child: const Center(
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2.2,
                                                      color: _accent,
                                                    ),
                                                  ),
                                                );
                                              },
                                              errorBuilder:
                                                  (context, error, stack) {
                                                return ColoredBox(
                                                  color: glassFill,
                                                  child: Center(
                                                    child: Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons.image_outlined,
                                                          color: _accent
                                                              .withValues(
                                                                  alpha: 0.8),
                                                          size: 40,
                                                        ),
                                                        const SizedBox(
                                                            height: 6),
                                                        Text(
                                                          'Foto Lampiran',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            color: _accent
                                                                .withValues(
                                                                    alpha: 0.8),
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],

                              // Judul Pengumuman
                              Text(
                                p.judul,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 21,
                                  height: 1.25,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Pembuat pengumuman
                              Row(
                                children: [
                                  Icon(
                                    Icons.person_outline_rounded,
                                    color: subColor,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      p.pembuat,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: subColor,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 14),
                              Container(
                                height: 1,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      isDark
                                          ? Colors.white.withValues(alpha: 0.14)
                                          : const Color(0xFF94A3B8)
                                              .withValues(alpha: 0.28),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Kartu baca frosted untuk isi pengumuman
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: glassFill,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: glassBorder),
                                  boxShadow: isDark
                                      ? null
                                      : [
                                          BoxShadow(
                                            color:
                                                _navy.withValues(alpha: 0.04),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                ),
                                child: SelectableText(
                                  isiTampil,
                                  style: TextStyle(
                                    color: bodyTextColor,
                                    fontSize: 14.5,
                                    height: 1.62,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 0.05,
                                  ),
                                ),
                              ),

                              if (p.adaLampiran && !adaGambar) ...[
                                const SizedBox(height: 14),
                                Container(
                                  decoration: BoxDecoration(
                                    color: glassFill,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _accent.withValues(
                                          alpha: isDark ? 0.35 : 0.26),
                                    ),
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () async {
                                        final uri =
                                            Uri.tryParse(p.lampiranUrl!);
                                        if (uri != null &&
                                            await canLaunchUrl(uri)) {
                                          await launchUrl(
                                            uri,
                                            mode:
                                                LaunchMode.externalApplication,
                                          );
                                        }
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 34,
                                              height: 34,
                                              decoration: BoxDecoration(
                                                color: _accent.withValues(
                                                    alpha:
                                                        isDark ? 0.22 : 0.12),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.attach_file_rounded,
                                                color: _accent,
                                                size: 18,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                p.lampiranNama ??
                                                    'Buka lampiran',
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: textColor,
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const Icon(
                                              Icons.open_in_new_rounded,
                                              color: _accent,
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ]),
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
    },
  );
}

/// Memeriksa dan menampilkan pop-up pengumuman aktif untuk role tertentu.
/// Dipanggil di initState/postFrameCallback seluruh dashboard role.
Future<void> periksaDanTampilkanPopupPengumuman(
    BuildContext context, UserRole role) async {
  try {
    final list = await PengumumanService.tayangSekali(role);
    if (!context.mounted || list.isEmpty) return;
    await showPengumumanPopup(context, list.first);
  } catch (_) {}
}

/// Pop-up "Pengumuman Terbaru" bergaya frosted glassmorphism: menggunakan
/// `BackdropFilter` untuk membiaskan dashboard di belakang kartu, header kaca
/// bergradasi navy/merah tanpa ornamen lingkaran generik, kotak ringkasan
/// frosted, dan dua tombol aksi ("Nanti" kaca & "Baca Detail").
Future<void> showPengumumanPopup(BuildContext context, Pengumuman p) async {
  // Tandai sudah dibaca, tetapi jangan sampai error mengganggu UI.
  PengumumanService.tandaiDibaca(p.id).catchError((_) {});

  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup pengumuman',
    barrierColor: const Color(0xFF061124).withValues(alpha: 0.48),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, anim, secondaryAnim) {
      final Size screen = MediaQuery.of(ctx).size;
      final double horizontalPad = screen.width < 360 ? 14.0 : 20.0;
      final double popupWidth =
          (screen.width - (horizontalPad * 2)).clamp(280.0, 380.0);

      return Material(
        type: MaterialType.transparency,
        child: Center(
          child: SingleChildScrollView(
            padding:
                EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 24),
            child: _PengumumanPopupCard(
              pengumuman: p,
              width: popupWidth,
              onClose: () {
                if (Navigator.of(ctx).canPop()) {
                  Navigator.of(ctx).pop();
                }
              },
              onOpenImage: (url) => _bukaGambarPenuh(context, url),
              onReadDetail: () {
                if (Navigator.of(ctx).canPop()) {
                  Navigator.of(ctx).pop();
                }
                showPengumumanDetail(context, p);
              },
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, anim, secondaryAnim, child) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutCubic,
      );

      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _PengumumanPopupCard extends StatelessWidget {
  final Pengumuman pengumuman;
  final double width;
  final VoidCallback onClose;
  final ValueChanged<String> onOpenImage;
  final VoidCallback onReadDetail;

  const _PengumumanPopupCard({
    required this.pengumuman,
    required this.width,
    required this.onClose,
    required this.onOpenImage,
    required this.onReadDetail,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool adaGambar = _lampiranAdalahGambar(pengumuman);
    final bool penting = pengumuman.isPenting;

    final Color textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final Color subColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    const double cardRadius = 24;

    return Container(
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.44 : 0.18),
            blurRadius: 34,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: (penting ? const Color(0xFFDC2626) : _navy)
                .withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(cardRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: CustomPaint(
            foregroundPainter: _FrostedGlassEdgePainter(
              radius: cardRadius,
              isDark: isDark,
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(cardRadius),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [
                          const Color(0xFF162033).withValues(alpha: 0.84),
                          const Color(0xFF0F172A).withValues(alpha: 0.78),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.85),
                          const Color(0xFFF0F9FF).withValues(alpha: 0.74),
                          Colors.white.withValues(alpha: 0.82),
                        ],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(
                    isDark: isDark,
                    adaGambar: adaGambar,
                    penting: penting,
                  ),
                  _buildBody(
                    isDark: isDark,
                    adaGambar: adaGambar,
                    penting: penting,
                    textColor: textColor,
                    subColor: subColor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader({
    required bool isDark,
    required bool adaGambar,
    required bool penting,
  }) {
    final String labelHeader =
        penting ? 'PENGUMUMAN PENTING' : 'PENGUMUMAN TERBARU';

    return Stack(
      children: [
        Container(
          height: adaGambar ? 172 : 128,
          width: double.infinity,
          decoration: adaGambar
              ? null
              : BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: penting
                        ? [
                            const Color(0xFF7F1D1D).withValues(alpha: 0.90),
                            const Color(0xFFB91C1C).withValues(alpha: 0.84),
                            const Color(0xFFDC2626).withValues(alpha: 0.78),
                          ]
                        : [
                            const Color(0xFF071938).withValues(alpha: 0.90),
                            _navy.withValues(alpha: 0.84),
                            const Color(0xFF174A9E).withValues(alpha: 0.76),
                          ],
                  ),
                ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (adaGambar) ...[
                InkWell(
                  onTap: () => onOpenImage(
                    pengumuman.lampiranUrlLengkap ?? pengumuman.lampiranUrl!,
                  ),
                  child: Image.network(
                    pengumuman.lampiranUrlLengkap ?? pengumuman.lampiranUrl!,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return ColoredBox(
                        color: isDark
                            ? const Color(0xFF1B2332)
                            : const Color(0xFFEDEFF2),
                        child: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _accent,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stack) {
                      return ColoredBox(
                        color: isDark
                            ? const Color(0xFF1B2332)
                            : const Color(0xFFEDEFF2),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.image_outlined,
                                color: _accent.withValues(alpha: 0.8),
                                size: 36,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Foto Lampiran',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: _accent.withValues(alpha: 0.8),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.24),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.56),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  bottom: 12,
                  child: _buildGlassPillBadge(
                    icon: penting
                        ? Icons.campaign_rounded
                        : Icons.notifications_active_rounded,
                    label: labelHeader,
                  ),
                ),
              ] else ...[
                // Kilau diagonal halus khas permukaan kaca
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.14),
                          Colors.white.withValues(alpha: 0.03),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.42, 1.0],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipOval(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.36),
                                width: 1.3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(
                              penting
                                  ? Icons.campaign_rounded
                                  : Icons.notifications_active_rounded,
                              color: Colors.white,
                              size: 25,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildGlassPillBadge(label: labelHeader),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
              ],
            ],
          ),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: _TapScale(
            onTap: onClose,
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.34),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 17,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGlassPillBadge({IconData? icon, required String label}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.24),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.28),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: Colors.white, size: 13),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.75,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required bool isDark,
    required bool adaGambar,
    required bool penting,
    required Color textColor,
    required Color subColor,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _StatusChipBadge(penting: penting, isDark: isDark),
              const SizedBox(width: 8),
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: subColor,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        formatTanggalJam(pengumuman.tanggalTayang),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: subColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            pengumuman.judul,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: textColor,
              fontSize: 17.5,
              fontWeight: FontWeight.w800,
              height: 1.25,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.58),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.11)
                    : Colors.white.withValues(alpha: 0.88),
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: _navy.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Text(
              pengumuman.ringkasan,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark
                    ? const Color(0xFFCBD5E1)
                    : const Color(0xFF334155),
                fontSize: 13,
                height: 1.45,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          if (pengumuman.adaLampiran && !adaGambar) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: isDark ? 0.16 : 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _accent.withValues(alpha: isDark ? 0.28 : 0.20),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.attach_file_rounded,
                    size: 14,
                    color: _accent,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      pengumuman.lampiranNama ?? 'Memiliki berkas lampiran',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: _accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 92,
                height: 44,
                child: _TapScale(
                  onTap: onClose,
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.14)
                            : Colors.white.withValues(alpha: 0.90),
                        width: 1.1,
                      ),
                      boxShadow: isDark
                          ? null
                          : [
                              BoxShadow(
                                color: _navy.withValues(alpha: 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Nanti',
                        style: TextStyle(
                          color: subColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: _TapScale(
                    onTap: onReadDetail,
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: penting
                              ? const [
                                  Color(0xFFDC2626),
                                  Color(0xFFB91C1C),
                                ]
                              : const [
                                  _navy,
                                  Color(0xFF123A85),
                                ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (penting ? const Color(0xFFDC2626) : _navy)
                                .withValues(alpha: 0.30),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Baca Detail',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Badge kapsul status pengumuman (`PENTING` / `INFO`) bergaya kaca.
class _StatusChipBadge extends StatelessWidget {
  final bool penting;
  final bool isDark;

  const _StatusChipBadge({
    required this.penting,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final Color badgeColor =
        penting ? const Color(0xFFEF4444) : const Color(0xFF0284C7);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: isDark ? 0.22 : 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: badgeColor.withValues(alpha: isDark ? 0.38 : 0.24),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            penting ? Icons.priority_high_rounded : Icons.campaign_rounded,
            size: 13.5,
            color: badgeColor,
          ),
          const SizedBox(width: 4),
          Text(
            penting ? 'PENTING' : 'INFO',
            style: TextStyle(
              color: badgeColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Melukis tepian spekular tipis pada permukaan dialog/sheet kaca.
class _FrostedGlassEdgePainter extends CustomPainter {
  final double radius;
  final bool isDark;
  final bool topCornersOnly;

  const _FrostedGlassEdgePainter({
    required this.radius,
    required this.isDark,
    this.topCornersOnly = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = topCornersOnly
        ? Rect.fromLTWH(0.75, 0.75, size.width - 1.5, size.height + 2)
        : (Offset.zero & size).deflate(0.75);
    final borderRadius = topCornersOnly
        ? BorderRadius.vertical(top: Radius.circular(radius - 0.75))
        : BorderRadius.circular(radius - 0.75);
    final rrect = borderRadius.toRRect(rect);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.26),
                const Color(0xFF7DD3FC).withValues(alpha: 0.10),
                Colors.white.withValues(alpha: 0.16),
              ]
            : [
                Colors.white.withValues(alpha: 0.94),
                const Color(0xFFBAE6FD).withValues(alpha: 0.48),
                Colors.white.withValues(alpha: 0.72),
              ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Offset.zero & size);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _FrostedGlassEdgePainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.isDark != isDark ||
      oldDelegate.topCornersOnly != topCornersOnly;
}

/// Kartu "Berita & Pengumuman" gaya banner untuk dashboard kelima role
/// (bukan SDM). Ditampilkan di bagian bawah Beranda.
///
/// - Memakai stream realtime -> otomatis ter-update saat SDM menambah/
///   mengubah/menghapus/(batal) publikasi.
/// - Hanya memfilter pengumuman yang SEDANG TAYANG untuk [role].
/// - Bila tidak ada, mengembalikan [SizedBox.shrink] (kartu tidak muncul).
/// - Menyentuh kartu membuka pop-up detail (showPengumumanDetail).
class PengumumanCard extends StatefulWidget {
  final UserRole role;
  final VoidCallback? onLihatSemua;

  const PengumumanCard({super.key, required this.role, this.onLihatSemua});

  @override
  State<PengumumanCard> createState() => _PengumumanCardState();
}

class _PengumumanCardState extends State<PengumumanCard> {
  final PageController _pc = PageController();
  int _current = 0;
  List<Pengumuman>? _cachedList;

  @override
  void initState() {
    super.initState();
    _muatAwal();
  }

  Future<void> _muatAwal() async {
    try {
      final res = await PengumumanService.tayangSekali(widget.role);
      if (mounted && res.isNotEmpty) {
        setState(() => _cachedList = res);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Pengumuman>>(
      initialData: _cachedList,
      stream: PengumumanService.streamTayang(widget.role),
      builder: (context, snapshot) {
        final list = snapshot.data ?? _cachedList ?? const <Pengumuman>[];
        if (list.isEmpty) return const SizedBox.shrink();

        // Index halaman aktif untuk indikator titik, dijaga tetap valid
        // bila jumlah pengumuman berubah (mis. ada yang dihapus).
        final aktif = _current.clamp(0, list.length - 1);

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Berita & Pengumuman',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B2733),
                      ),
                    ),
                  ),
                  if (widget.onLihatSemua != null)
                    InkWell(
                      onTap: widget.onLihatSemua,
                      borderRadius: BorderRadius.circular(20),
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Text('Lihat semua',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _accent)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              // Satu pengumuman: kartu tunggal. Lebih dari satu: carousel
              // yang bisa DIGESER KE SAMPING, dengan indikator titik di bawah.
              if (list.length == 1)
                _banner(context, list.first)
              else ...[
                SizedBox(
                  height: 168,
                  child: PageView.builder(
                    controller: _pc,
                    itemCount: list.length,
                    onPageChanged: (i) => setState(() => _current = i),
                    itemBuilder: (context, i) => _banner(context, list[i]),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(list.length, (i) {
                    final isAktif = i == aktif;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: isAktif ? 20 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: isAktif
                            ? _accent
                            : _accent.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Satu kartu banner pengumuman. Dipakai untuk kartu tunggal maupun tiap
  /// halaman carousel ketika pengumuman lebih dari satu (geser ke samping).
  Widget _banner(BuildContext context, Pengumuman p) {
    final penting = p.isPenting;
    final bool adaGambar = _lampiranAdalahGambar(p);

    return _StaggerIn(
      index: 0,
      child: _TapScale(
        onTap: () => showPengumumanDetail(context, p),
        child: Container(
          height: 168,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [Color(0xFF0D2C6E), Color(0xFF123A85)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            image: adaGambar
                ? DecorationImage(
                    image: NetworkImage(p.lampiranUrlLengkap ?? p.lampiranUrl!),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withValues(alpha: 0.35),
                      BlendMode.darken,
                    ),
                    onError: (_, __) {},
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: _navy.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.05),
                        Colors.black.withValues(alpha: 0.55),
                      ],
                    ),
                  ),
                ),
              ),
              if (!adaGambar)
                Positioned(
                  right: -12,
                  top: -12,
                  child: Icon(
                    Icons.campaign_rounded,
                    size: 120,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              if (penting)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE74C3C),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('PENTING',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5)),
                  ),
                ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.38),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.event_rounded,
                              size: 13, color: Colors.white),
                          const SizedBox(width: 5),
                          Text(
                            formatTanggalJam(p.tanggalTayang),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      p.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wrapper interaksi sederhana: memberi efek mengecil (scale-down) saat
/// ditekan dan kembali membesar saat dilepas, memberi umpan balik sentuhan
/// yang terasa hidup pada kartu/tombol yang dibungkusnya.
class _TapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const _TapScale({required this.child, required this.onTap});

  @override
  State<_TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<_TapScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}