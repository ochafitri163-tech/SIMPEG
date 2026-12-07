import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import '../models/pengaduan_model.dart';
import '../models/pengaduan_service.dart';
import '../models/pengumuman_model.dart';
import '../models/user_role.dart';
import '../screens/shared/detail_pengaduan_screen.dart';
import '../services/notification_nav_helper.dart';
import '../services/onesignal_service.dart';
import '../services/realtime_notification_service.dart';
import '../theme/app_colors.dart';
import 'glass_ui.dart';
import 'pengumuman_card.dart' show showPengumumanDetail;

/// Ikon lonceng notifikasi yang dipasang di AppBar tiap dashboard.
/// Menampilkan badge jumlah notifikasi belum dibaca milik user yang
/// sedang login, dan saat ditekan membuka daftar notifikasinya.
class NotificationBell extends StatefulWidget {
  final UserRole role;
  final AppUser user;
  const NotificationBell({super.key, required this.role, required this.user});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  static const Color _navy = Color(0xFF0D2C6E);

  int _belumDibaca = 0;
  Timer? _pollTimer;
  final Set<int> _knownNotifIds = {};
  bool _seededKnownIds = false;

  @override
  void initState() {
    super.initState();
    NotificationService.bellVersion.addListener(_onBellSignal);
    OneSignalService.foregroundVersion.addListener(_onForegroundPush);
    _sinkronkanNotifikasi(announceNew: false);
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) _sinkronkanNotifikasi(announceNew: true);
    });
  }

  @override
  void dispose() {
    NotificationService.bellVersion.removeListener(_onBellSignal);
    OneSignalService.foregroundVersion.removeListener(_onForegroundPush);
    _pollTimer?.cancel();
    super.dispose();
  }

  void _onBellSignal() {
    if (mounted) _muatJumlahBelumDibaca();
  }

  void _onForegroundPush() {
    if (mounted) _sinkronkanNotifikasi(announceNew: false);
  }

  Future<void> _sinkronkanNotifikasi({required bool announceNew}) async {
    try {
      final list = await NotificationService.untukSaya();
      final unread = list.where((n) => n['dibaca'] != true).length;

      if (!_seededKnownIds) {
        for (final n in list) {
          final id = (n['id'] as num?)?.toInt();
          if (id != null) _knownNotifIds.add(id);
        }
        _seededKnownIds = true;
      } else if (announceNew) {
        for (final n in list) {
          final id = (n['id'] as num?)?.toInt();
          if (id != null && !_knownNotifIds.contains(id)) {
            _knownNotifIds.add(id);
            if (n['dibaca'] != true) {
              RealtimeNotificationService.instance.showNotification(
                title: (n['judul'] ?? 'SIMPEG').toString(),
                body: (n['pesan'] ?? '').toString(),
              );
            }
          }
        }
      }

      if (mounted) setState(() => _belumDibaca = unread);
    } catch (_) {
      // Diamkan -- badge tetap terjaga kalau gagal fetch sementara.
    }
  }

  Future<void> _muatJumlahBelumDibaca() async {
    try {
      final jumlah = await NotificationService.belumDibaca();
      if (mounted) setState(() => _belumDibaca = jumlah);
    } catch (_) {
      // Diamkan -- badge tetap 0 kalau gagal fetch, tidak mengganggu UI.
    }
  }

  /// Dipanggil saat satu item notifikasi ditekan/di-tap.
  /// 1. Tandai notifikasi itu sudah dibaca.
  /// 2. Tutup bottom sheet daftar notifikasi.
  /// 3. Arahkan ke tujuan sesuai jenis notifikasinya:
  ///    - punya `pengumuman_id` ATAU judul/pesan mengandung "Pengumuman" ->
  ///      munculkan POPUP detail pengumuman DI ATAS layar yang sedang dibuka.
  ///    - punya `pengaduan_id` -> buka halaman detail Pengaduan.
  ///    - cuti -> buka form / persetujuan cuti.
  ///    - gaji/payroll/insentif -> buka slip gaji.
  ///    - thr -> buka THR.
  ///    - lembur -> buka lembur.
  ///    - dokumen / sk -> buka dokumen resmi.
  Future<void> _bukaNotifikasi(Map<String, dynamic> n) async {
    final notifId = (n['id'] as num?)?.toInt();
    if (notifId != null) {
      await NotificationService.tandaiDibaca(notifId);
      await _muatJumlahBelumDibaca();
    }

    final pengumumanId = int.tryParse(n['pengumuman_id']?.toString() ?? '');
    var pengaduanId = int.tryParse(n['pengaduan_id']?.toString() ?? '');
    final taskId = int.tryParse(n['task_id']?.toString() ?? '');
    final judul = (n['judul'] as String? ?? '').toLowerCase();
    final pesan = (n['pesan'] as String? ?? '').toLowerCase();
    if (pengaduanId == null) {
      final match = RegExp(
        r'pengaduan\s+#?(\d+)',
        caseSensitive: false,
      ).firstMatch('$judul $pesan');
      if (match != null) {
        pengaduanId = int.tryParse(match.group(1) ?? '');
      }
    }
    final adalahNotifPengumuman =
        pengumumanId != null || judul.contains('pengumuman') || pesan.contains('pengumuman');

    if (!mounted) return;
    Navigator.of(context).pop(); // tutup bottom sheet daftar notifikasi

    if (pengaduanId != null) {
      final targetPengaduanId = pengaduanId;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PengaduanDetailScreen(
            user: widget.user,
            pengaduanId: targetPengaduanId,
            showAction: true,
          ),
        ),
      );
      return;
    }

    if (taskId != null || judul.contains('penugasan') || judul.contains('tugas') || pesan.contains('ditunjuk')) {
      await NotificationNavHelper.openTugasSaya();
      return;
    }

    if (adalahNotifPengumuman) {
      Pengumuman? p;
      try {
        if (pengumumanId != null) {
          p = await PengumumanService.ambilById(pengumumanId);
        }
        if (p == null) {
          // Fallback: pengumuman TERBARU yang tayang untuk role user ini.
          final list = await PengumumanService.tayangSekali(widget.role);
          if (list.isNotEmpty) p = list.first;
        }
      } catch (_) {}

      if (p != null && mounted) {
        // Popup langsung di atas layar saat ini, tanpa berpindah halaman.
        showPengumumanDetail(context, p);
      }
      return;
    }

    // Navigasi untuk kategori notifikasi lainnya
    if (judul.contains('cuti') || pesan.contains('cuti')) {
      await NotificationNavHelper.openCuti();
      return;
    }

    if (judul.contains('tunjangan pendidikan') || pesan.contains('tunjangan pendidikan')) {
      await NotificationNavHelper.openTunjanganPendidikan();
      return;
    }

    if (judul.contains('insentif') || pesan.contains('insentif')) {
      await NotificationNavHelper.openInsentif();
      return;
    }

    if (judul.contains('gaji') ||
        judul.contains('payroll') ||
        judul.contains('potongan') ||
        pesan.contains('gaji') ||
        pesan.contains('payroll')) {
      await NotificationNavHelper.openPayroll();
      return;
    }

    if (judul.contains('thr') || pesan.contains('thr')) {
      await NotificationNavHelper.openThr();
      return;
    }

    if (judul.contains('lembur') || pesan.contains('lembur')) {
      await NotificationNavHelper.openLembur();
      return;
    }

    if (judul.contains('absensi') || pesan.contains('absensi')) {
      await NotificationNavHelper.openAbsensi();
      return;
    }

    if (judul.contains('sanksi') || pesan.contains('sanksi')) {
      await NotificationNavHelper.openSanksi();
      return;
    }

    if (judul.contains('golongan') || pesan.contains('golongan')) {
      await NotificationNavHelper.openGolongan();
      return;
    }

    if (judul.contains('jabatan') || pesan.contains('jabatan')) {
      await NotificationNavHelper.openJabatan();
      return;
    }

    if (judul.contains('pendidikan') || pesan.contains('pendidikan')) {
      await NotificationNavHelper.openPendidikan();
      return;
    }

    if (judul.contains('keluarga') || pesan.contains('keluarga')) {
      await NotificationNavHelper.openKeluarga();
      return;
    }

    if (judul.contains('prestasi') || pesan.contains('prestasi')) {
      await NotificationNavHelper.openPrestasi();
      return;
    }

    if (judul.contains('dokumen') ||
        judul.contains('sk ') ||
        judul.contains('sk sanksi') ||
        pesan.contains('dokumen') ||
        pesan.contains('berkas')) {
      await NotificationNavHelper.openDokumen();
      return;
    }
  }

  void _bukaDaftarNotifikasi() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: false,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xFF061124).withValues(alpha: 0.44),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return FutureBuilder<List<Map<String, dynamic>>>(
              future: NotificationService.untukSaya(),
              builder: (context, snapshot) {
                final notif = snapshot.data ?? [];
                final isLoading =
                    snapshot.connectionState == ConnectionState.waiting;
                final isDark = AppColors.isDark(ctx);
                final Color accentColor =
                    isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
                final Color primaryText = AppColors.textPrimary(ctx);
                final Color secondaryText = AppColors.textSecondary(ctx);
                const double sheetRadius = 28;

                return Container(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(ctx).size.height * 0.78,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(sheetRadius),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            Colors.black.withValues(alpha: isDark ? 0.44 : 0.16),
                        blurRadius: 30,
                        offset: const Offset(0, -10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(sheetRadius),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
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
                                    const Color(0xFF162033)
                                        .withValues(alpha: 0.88),
                                    const Color(0xFF0F172A)
                                        .withValues(alpha: 0.84),
                                  ]
                                : [
                                    Colors.white.withValues(alpha: 0.88),
                                    const Color(0xFFF0F9FF)
                                        .withValues(alpha: 0.80),
                                    Colors.white.withValues(alpha: 0.86),
                                  ],
                          ),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.15)
                                : Colors.white.withValues(alpha: 0.92),
                            width: 1.2,
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Center(
                                  child: Container(
                                    width: 42,
                                    height: 4.5,
                                    margin: const EdgeInsets.only(bottom: 14),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.24)
                                          : const Color(0xFF94A3B8)
                                              .withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    GlassIconBox(
                                      icon: Icons.notifications_rounded,
                                      color: accentColor,
                                      size: 36,
                                      iconSize: 19,
                                      borderRadius: 11,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: GlassTrailingRow(
                                        gap: 8,
                                        maxTrailingFraction: 0.60,
                                        leading: Text(
                                          'Notifikasi',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w800,
                                            color: primaryText,
                                          ),
                                        ),
                                        trailing: TextButton(
                                          onPressed: () async {
                                            await NotificationService
                                                .tandaiSemuaDibaca();
                                            setSheetState(() {});
                                            await _muatJumlahBelumDibaca();
                                          },
                                          style: TextButton.styleFrom(
                                            foregroundColor: accentColor,
                                            backgroundColor: accentColor
                                                .withValues(
                                                    alpha: isDark ? 0.16 : 0.10),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 11,
                                              vertical: 7,
                                            ),
                                            minimumSize: Size.zero,
                                            tapTargetSize:
                                                MaterialTapTargetSize.shrinkWrap,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                              side: BorderSide(
                                                color: accentColor.withValues(
                                                    alpha:
                                                        isDark ? 0.34 : 0.22),
                                              ),
                                            ),
                                          ),
                                          child: const Text(
                                            'Tandai semua dibaca',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  height: 1,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        isDark
                                            ? Colors.white
                                                .withValues(alpha: 0.14)
                                            : const Color(0xFF94A3B8)
                                                .withValues(alpha: 0.24),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Flexible(
                                  child: isLoading
                                      ? Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 34),
                                          child: Center(
                                            child: CircularProgressIndicator(
                                              color: accentColor,
                                            ),
                                          ),
                                        )
                                      : notif.isEmpty
                                          ? GlassSurface(
                                              borderRadius: 16,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 20,
                                                vertical: 28,
                                              ),
                                              child: Center(
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    GlassIconBox(
                                                      icon: Icons
                                                          .notifications_none_rounded,
                                                      color: accentColor,
                                                      size: 46,
                                                      iconSize: 24,
                                                      borderRadius: 14,
                                                    ),
                                                    const SizedBox(height: 12),
                                                    Text(
                                                      'Belum ada notifikasi.',
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: secondaryText,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            )
                                          : ListView.builder(
                                              shrinkWrap: true,
                                              itemCount: notif.length,
                                              itemBuilder: (_, i) {
                                                final n = notif[i];
                                                final dibaca =
                                                    (n['dibaca'] ?? false)
                                                        as bool;
                                                final waktu = DateTime.tryParse(
                                                        (n['waktu'] ?? '')
                                                            .toString()) ??
                                                    DateTime.now();
                                                final jStr =
                                                    (n['judul'] as String? ??
                                                            '')
                                                        .toLowerCase();
                                                final pStr =
                                                    (n['pesan'] as String? ??
                                                            '')
                                                        .toLowerCase();
                                                final adaTujuan = n[
                                                            'pengumuman_id'] !=
                                                        null ||
                                                    n['pengaduan_id'] != null ||
                                                    n['task_id'] != null ||
                                                    jStr.contains('pengumuman') ||
                                                    pStr.contains('pengumuman') ||
                                                    jStr.contains('cuti') ||
                                                    pStr.contains('cuti') ||
                                                    jStr.contains('insentif') ||
                                                    pStr.contains('insentif') ||
                                                    jStr.contains('gaji') ||
                                                    pStr.contains('gaji') ||
                                                    jStr.contains('payroll') ||
                                                    pStr.contains('payroll') ||
                                                    jStr.contains('potongan') ||
                                                    jStr.contains('thr') ||
                                                    pStr.contains('thr') ||
                                                    jStr.contains('lembur') ||
                                                    pStr.contains('lembur') ||
                                                    jStr.contains('absensi') ||
                                                    pStr.contains('absensi') ||
                                                    jStr.contains('sanksi') ||
                                                    pStr.contains('sanksi') ||
                                                    jStr.contains('golongan') ||
                                                    jStr.contains('jabatan') ||
                                                    jStr.contains('pendidikan') ||
                                                    jStr.contains('keluarga') ||
                                                    jStr.contains('prestasi') ||
                                                    jStr.contains('dokumen') ||
                                                    pStr.contains('dokumen') ||
                                                    jStr.contains('sk') ||
                                                    pStr.contains('sk');
                                                final Color unreadDotColor =
                                                    isDark
                                                        ? const Color(
                                                            0xFF38BDF8)
                                                        : _navy;

                                                return GlassSurface(
                                                  margin: const EdgeInsets.only(
                                                      bottom: 10),
                                                  borderRadius: 16,
                                                  padding: EdgeInsets.zero,
                                                  tintColor: dibaca
                                                      ? null
                                                      : const Color(0xFF0284C7),
                                                  borderColor: dibaca
                                                      ? null
                                                      : const Color(0xFF0284C7)
                                                          .withValues(
                                                              alpha: isDark
                                                                  ? 0.38
                                                                  : 0.26),
                                                  child: Material(
                                                    color: Colors.transparent,
                                                    child: InkWell(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              16),
                                                      splashColor: accentColor
                                                          .withValues(
                                                              alpha: 0.08),
                                                      onTap: () =>
                                                          _bukaNotifikasi(n),
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 14,
                                                          vertical: 12,
                                                        ),
                                                        child: Row(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Container(
                                                              margin:
                                                                  const EdgeInsets
                                                                      .only(
                                                                top: 5,
                                                                right: 10,
                                                              ),
                                                              width: 8.5,
                                                              height: 8.5,
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: dibaca
                                                                    ? Colors
                                                                        .transparent
                                                                    : unreadDotColor,
                                                                shape: BoxShape
                                                                    .circle,
                                                                boxShadow: dibaca
                                                                    ? null
                                                                    : [
                                                                        BoxShadow(
                                                                          color: unreadDotColor.withValues(alpha: 0.36),
                                                                          blurRadius: 6,
                                                                        ),
                                                                      ],
                                                              ),
                                                            ),
                                                            Expanded(
                                                              child: Column(
                                                                crossAxisAlignment:
                                                                    CrossAxisAlignment
                                                                        .start,
                                                                children: [
                                                                  Text(
                                                                    (n['judul'] ??
                                                                            '')
                                                                        .toString(),
                                                                    style:
                                                                        TextStyle(
                                                                      fontSize:
                                                                          13.5,
                                                                      fontWeight: dibaca
                                                                          ? FontWeight
                                                                              .w600
                                                                          : FontWeight
                                                                              .w800,
                                                                      color:
                                                                          primaryText,
                                                                    ),
                                                                  ),
                                                                  const SizedBox(
                                                                      height: 3),
                                                                  Text(
                                                                    (n['pesan'] ??
                                                                            '')
                                                                        .toString(),
                                                                    style:
                                                                        TextStyle(
                                                                      fontSize:
                                                                          12.2,
                                                                      height:
                                                                          1.38,
                                                                      color:
                                                                          secondaryText,
                                                                    ),
                                                                  ),
                                                                  if (n['pengaduan_status'] !=
                                                                          null &&
                                                                      n['pengaduan_status']
                                                                          .toString()
                                                                          .trim()
                                                                          .isNotEmpty) ...[
                                                                    const SizedBox(
                                                                        height:
                                                                            6),
                                                                    Builder(
                                                                      builder:
                                                                          (_) {
                                                                        final st =
                                                                            n['pengaduan_status'].toString();
                                                                        final stLower =
                                                                            st.toLowerCase();
                                                                        final isDone = stLower ==
                                                                                'selesai' ||
                                                                            stLower ==
                                                                                'arsip';
                                                                        final label =
                                                                            (n['pengaduan_status_label'] ?? st)
                                                                                .toString();
                                                                        final noSk =
                                                                            (n['nomor_surat_putusan'] ?? '')
                                                                                .toString()
                                                                                .trim();
                                                                        final teks = noSk.isNotEmpty &&
                                                                                stLower ==
                                                                                    'selesai'
                                                                            ? 'Status saat ini: $label · $noSk'
                                                                            : 'Status saat ini: $label';
                                                                        final Color pillBase = isDone
                                                                            ? const Color(0xFF16A34A)
                                                                            : const Color(0xFF0284C7);
                                                                        final Color pillFg = isDone
                                                                            ? (isDark ? const Color(0xFF6EE7B7) : const Color(0xFF15803D))
                                                                            : (isDark ? const Color(0xFF7DD3FC) : _navy);
                                                                        return Container(
                                                                          padding:
                                                                              const EdgeInsets.symmetric(
                                                                            horizontal:
                                                                                8,
                                                                            vertical:
                                                                                3.5,
                                                                          ),
                                                                          decoration:
                                                                              BoxDecoration(
                                                                            color:
                                                                                pillBase.withValues(alpha: isDark ? 0.20 : 0.11),
                                                                            borderRadius:
                                                                                BorderRadius.circular(8),
                                                                            border:
                                                                                Border.all(
                                                                              color: pillBase.withValues(alpha: isDark ? 0.36 : 0.22),
                                                                            ),
                                                                          ),
                                                                          child:
                                                                              Text(
                                                                            teks,
                                                                            style:
                                                                                TextStyle(
                                                                              fontSize: 10.5,
                                                                              fontWeight: FontWeight.w700,
                                                                              color: pillFg,
                                                                            ),
                                                                          ),
                                                                        );
                                                                      },
                                                                    ),
                                                                  ],
                                                                  const SizedBox(
                                                                      height: 5),
                                                                  Row(
                                                                    children: [
                                                                      Icon(
                                                                        Icons
                                                                            .schedule_rounded,
                                                                        size:
                                                                            11.5,
                                                                        color:
                                                                            accentColor,
                                                                      ),
                                                                      const SizedBox(
                                                                          width:
                                                                              4),
                                                                      Flexible(
                                                                        child:
                                                                            Text(
                                                                          formatTanggalJam(
                                                                              waktu),
                                                                          maxLines:
                                                                              1,
                                                                          overflow:
                                                                              TextOverflow.ellipsis,
                                                                          style:
                                                                              TextStyle(
                                                                            fontSize:
                                                                                11,
                                                                            fontWeight:
                                                                                FontWeight.w500,
                                                                            color:
                                                                                secondaryText,
                                                                          ),
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                            if (adaTujuan)
                                                              Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .only(
                                                                  top: 4,
                                                                  left: 6,
                                                                ),
                                                                child: Icon(
                                                                  Icons
                                                                      .chevron_right_rounded,
                                                                  size: 18,
                                                                  color: secondaryText
                                                                      .withValues(
                                                                          alpha:
                                                                              0.75),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                ),
                              ],
                            ),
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
      },
    ).whenComplete(() => _muatJumlahBelumDibaca());
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_rounded),
          tooltip: 'Notifikasi',
          onPressed: _bukaDaftarNotifikasi,
        ),
        if (_belumDibaca > 0)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                  color: Color(0xFFE74C3C), shape: BoxShape.circle),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                _belumDibaca > 9 ? '9+' : '$_belumDibaca',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
      ],
    );
  }
}