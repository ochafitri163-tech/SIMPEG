import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models/user_role.dart';
import 'screens/pegawai/pegawai_dashboard.dart';
import 'services/api_service.dart';
import 'services/notification_nav_helper.dart';
import 'services/remembered_account_service.dart';
import 'services/onesignal_service.dart';
import 'services/audit_log_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'widgets/turnstile_captcha_widget.dart';
import 'utils/app_routes.dart';

class LoginScreen extends StatefulWidget {
  static const String turnstileSiteKey = String.fromEnvironment(
    'TURNSTILE_SITE_KEY',
    defaultValue: '0x4AAAAAAGcOhn2TwEZb5YRK',
  );

  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  /// Palet utama selaras dengan identitas PERUMDAM Tirta Darma Ayu.
  static const Color _navy = Color(0xFF0D2C6E);
  static const Color _navyLight = Color(0xFF123A85);

  /// Warna teks & permukaan kaca terang.
  static const Color _textDark = Color(0xFF16233A);
  static const Color _textMuted = Color(0xFF6B7789);
  static const Color _borderColor = Color(0xFF94A3B8);

  /// Konfigurasi batas percobaan login & waktu penguncian
  static const int _maxFailedAttempts = 5;
  static const int _lockoutMinutes = 5;
  static const String _keyFailedAttempts = 'login_failed_attempts';
  static const String _keyLockoutUntil = 'login_lockout_until';

  final TextEditingController _nikController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _nikFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  final GlobalKey<TurnstileCaptchaWidgetState> _turnstileKey =
      GlobalKey<TurnstileCaptchaWidgetState>();

  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  bool _obscurePassword = true;
  String? _captchaToken;
  bool _isLoading = false;

  /// Status batas percobaan gagal & penguncian (lockout)
  int _failedAttempts = 0;
  DateTime? _lockoutUntil;
  Duration _remainingLockout = Duration.zero;
  Timer? _lockoutTimer;

  bool get _isLockedOut =>
      _lockoutUntil != null && _remainingLockout.inSeconds > 0;

  /// Status checkbox "Ingat saya".
  bool _ingatSaya = false;

  /// Akun yang pernah login di perangkat ini (kredensial terenkripsi).
  List<AkunTersimpan> _akunTersimpan = const [];

  /// NIK akun tersimpan yang sedang dipilih (untuk highlight kartu).
  String? _nikDipilih;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _fadeAnim = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.03),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    ));
    _entranceController.forward();

    _muatAkunTersimpan();
    _checkLockoutStatus();
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _entranceController.dispose();
    _nikFocusNode.dispose();
    _passwordFocusNode.dispose();
    _nikController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  /// Cek apakah akun sedang dalam masa penguncian (lockout 5 menit)
  Future<void> _checkLockoutStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lockoutMs = prefs.getInt(_keyLockoutUntil) ?? 0;
      final attempts = prefs.getInt(_keyFailedAttempts) ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;

      if (lockoutMs > nowMs) {
        final until = DateTime.fromMillisecondsSinceEpoch(lockoutMs);
        if (!mounted) return;
        setState(() {
          _failedAttempts = attempts;
          _lockoutUntil = until;
          _remainingLockout = Duration(milliseconds: lockoutMs - nowMs);
        });
        _startLockoutCountdown();
      } else if (lockoutMs > 0 && lockoutMs <= nowMs) {
        // Durasi 5 menit sudah habis saat aplikasi tertutup
        await prefs.remove(_keyLockoutUntil);
        await prefs.setInt(_keyFailedAttempts, 0);
        if (!mounted) return;
        setState(() {
          _failedAttempts = 0;
          _lockoutUntil = null;
          _remainingLockout = Duration.zero;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _failedAttempts = attempts;
        });
      }
    } catch (_) {}
  }

  /// Menjalankan hitung mundur per detik saat akun terkunci
  void _startLockoutCountdown() {
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_lockoutUntil == null) {
        timer.cancel();
        return;
      }
      final remaining = _lockoutUntil!.difference(DateTime.now());
      if (remaining.isNegative || remaining.inSeconds <= 0) {
        timer.cancel();
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_keyLockoutUntil);
          await prefs.setInt(_keyFailedAttempts, 0);
        } catch (_) {}
        if (!mounted) return;
        setState(() {
          _failedAttempts = 0;
          _lockoutUntil = null;
          _remainingLockout = Duration.zero;
        });
        _showSnackBar(
          'Waktu kunci habis. Anda dapat mencoba login kembali.',
          const Color(0xFF27AE60),
        );
      } else {
        if (!mounted) return;
        setState(() {
          _remainingLockout = remaining;
        });
      }
    });
  }

  /// Format durasi sisa waktu lockout (contoh: 04:59)
  String _formatLockoutTime(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Catat percobaan gagal. Bila mencapai 5x, kunci akun selama 5 menit.
  Future<void> _recordFailedAttempt({required String reason}) async {
    _refreshCaptcha();
    try {
      final prefs = await SharedPreferences.getInstance();
      final newAttempts = _failedAttempts + 1;

      if (newAttempts >= _maxFailedAttempts) {
        final lockoutEnd =
            DateTime.now().add(const Duration(minutes: _lockoutMinutes));
        await prefs.setInt(_keyFailedAttempts, newAttempts);
        await prefs.setInt(
            _keyLockoutUntil, lockoutEnd.millisecondsSinceEpoch);
        if (!mounted) return;
        setState(() {
          _failedAttempts = newAttempts;
          _lockoutUntil = lockoutEnd;
          _remainingLockout = const Duration(minutes: _lockoutMinutes);
        });
        _startLockoutCountdown();
        _showSnackBar(
          'Gagal masuk 5 kali! Akses login dikunci selama 5 menit demi keamanan.',
          Colors.red,
        );
      } else {
        await prefs.setInt(_keyFailedAttempts, newAttempts);
        if (!mounted) return;
        setState(() {
          _failedAttempts = newAttempts;
        });
        final sisa = _maxFailedAttempts - newAttempts;
        _showSnackBar(
          '$reason (Percobaan $newAttempts/$_maxFailedAttempts, sisa $sisa kesempatan)',
          Colors.red,
        );
      }
    } catch (_) {
      _showSnackBar(reason, Colors.red);
    }
  }

  /// Ambil daftar akun tersimpan lalu isi otomatis akun terakhir dipakai.
  Future<void> _muatAkunTersimpan() async {
    final list = await RememberedAccountService.semua();
    if (!mounted) return;
    setState(() {
      _akunTersimpan = list;
      if (list.isNotEmpty) {
        _ingatSaya = true;
        _pakaiAkun(list.first, setStatePanggil: false);
      }
    });
  }

  /// Isi form dari akun tersimpan. User cukup isi captcha lalu tekan Login.
  void _pakaiAkun(AkunTersimpan akun, {bool setStatePanggil = true}) {
    _nikController.text = akun.nik;
    _passwordController.text = akun.password;
    _nikDipilih = akun.nik;
    _ingatSaya = true;
    if (setStatePanggil) setState(() {});
  }

  /// Hapus satu akun tersimpan dari perangkat (dengan konfirmasi).
  Future<void> _hapusAkun(AkunTersimpan akun) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus akun tersimpan?',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: Text(
          'Kredensial ${akun.nama} (${akun.nik}) akan dihapus dari '
          'perangkat ini. Sesi login yang sedang berjalan tidak terpengaruh.',
          style: const TextStyle(fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya != true) return;

    await RememberedAccountService.hapus(akun.nik);
    final list = await RememberedAccountService.semua();
    if (!mounted) return;
    setState(() {
      _akunTersimpan = list;
      if (_nikDipilih == akun.nik) {
        _nikDipilih = null;
        _nikController.clear();
        _passwordController.clear();
        _ingatSaya = list.isNotEmpty;
      }
    });
    _showSnackBar('Akun tersimpan dihapus', _navy);
  }

  /// Simpan / lupakan kredensial lalu masuk ke dashboard.
  /// Dipanggil hanya setelah autentikasi BERHASIL.
  Future<void> _selesaikanLogin(AppUser user) async {
    // Reset status failed attempts & lockout saat login berhasil
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyFailedAttempts);
      await prefs.remove(_keyLockoutUntil);
    } catch (_) {}
    _lockoutTimer?.cancel();
    _failedAttempts = 0;
    _lockoutUntil = null;
    _remainingLockout = Duration.zero;

    if (_ingatSaya) {
      await RememberedAccountService.simpan(
        nik: user.nik,
        nama: user.name,
        password: _passwordController.text,

      );
      // Beri tahu OS/browser agar Password Manager menawarkan simpan.
      TextInput.finishAutofillContext();
    } else {
      await RememberedAccountService.lupakanJikaAda(user.nik);
      TextInput.finishAutofillContext(shouldSave: false);
    }

    // Simpan data NIK pengguna ke SharedPreferences agar semua request API sinkron
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_nik', user.nik);
    await prefs.setString('user_nama', user.name);
    await prefs.setString('user_jabatan', user.jabatan);

    // Registrasi User NIK, Role & Divisi ke OneSignal untuk Target Push Notification
    await OneSignalService.instance.loginUser(
      user.nik,
      role: user.role.name,
      divisiKadiv: user.divisiKadiv?.name,
    );

    // Catat log aktivitas login secara silent ke Supabase
    AuditLogService.logAction(
      userNik: user.nik,
      userName: user.name,
      role: user.role.label,
      action: 'LOGIN',
      module: 'Autentikasi',
      description: 'Pengguna berhasil login ke sistem',
    );

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      buildSlideUpRoute(_dashboardForRole(user)),
    );
    await NotificationNavHelper.markDashboardReadyAndFlush();
  }

  void _resetCaptcha() {
    setState(() => _captchaToken = null);
    _turnstileKey.currentState?.reset();
  }

  void _refreshCaptcha() {
    _resetCaptcha();
  }

  Future<void> _login() async {
    // Cek apakah sistem sedang terkunci karena 5x percobaan gagal
    if (_isLockedOut) {
      _showSnackBar(
        'Akses login terkunci. Silakan tunggu ${_formatLockoutTime(_remainingLockout)} lagi.',
        Colors.red,
      );
      return;
    }

    if (_nikController.text.isEmpty || _passwordController.text.isEmpty) {
      _showSnackBar('NIK dan Kata Sandi wajib diisi', Colors.red);
      return;
    }
    // Verifikasi captcha jika bukan mode debug atau environment lokal
    if (!kDebugMode && !ApiService.baseUrl.contains('127.0.0.1') && !ApiService.baseUrl.contains('10.0.2.2')) {
      if (_captchaToken == null || _captchaToken!.isEmpty) {
        _showSnackBar(
          'Harap selesaikan verifikasi Cloudflare Turnstile terlebih dahulu',
          Colors.orange,
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    final nik = _nikController.text.trim();

    try {
      // 1. Autentikasi langsung ke API Laravel PostgreSQL
      final res = await ApiService.login(
        nik,
        _passwordController.text,
        captchaToken: _captchaToken,
      );

      if (res['success'] != true) {
        final msg = res['message']?.toString() ?? 'NIK atau Kata Sandi salah';
        await _recordFailedAttempt(reason: msg);
        return;
      }

      final userData = res['data']?['user'] as Map<String, dynamic>?;
      if (userData == null) {
        await _recordFailedAttempt(
            reason: 'Data pegawai tidak ditemukan dari server.');
        return;
      }

      // 2. Parse divisi kadiv
      final divisiStr = (userData['divisi_kadiv'] ?? '').toString();
      final divisi = divisiStr == 'administrasi'
          ? DivisiKadiv.administrasi
          : divisiStr == 'teknik'
              ? DivisiKadiv.teknik
              : null;

      final user = AppUser(
        nik: userData['nik']?.toString() ?? nik,
        name: (userData['nama'] ?? userData['name'] ?? 'Pegawai').toString(),
        gelar: (userData['gelar'] ?? '').toString(),
        jabatan: (userData['jabatan'] ?? '-').toString(),
        unitKerja: (userData['unit_kerja'] ?? '-').toString(),
        unitKerjaSingkat: (userData['unit_kerja_singkat'] ?? '-').toString(),
        golongan: (userData['golongan'] ?? '-').toString(),
        status: (userData['status'] ?? 'Pegawai Tetap').toString(),
        tempatTanggalLahir: (userData['tempat_tanggal_lahir'] ?? '').toString().isNotEmpty ? userData['tempat_tanggal_lahir'].toString() : '-',
        statusPernikahan: (userData['status_pernikahan'] ?? '').toString().isNotEmpty ? userData['status_pernikahan'].toString() : '-',
        alamat: (userData['alamat'] ?? '').toString().isNotEmpty ? userData['alamat'].toString() : '-',
        noTelp: (userData['no_telp'] ?? '').toString().isNotEmpty ? userData['no_telp'].toString() : '-',
        fotoUrl: ApiService.resolveUrl(userData['foto_url']?.toString()),
        role: UserRoleX.fromKode((userData['role'] ?? 'pegawai').toString()),
        divisiKadiv: divisi,
      );

      await ApiService.saveUserSession(user.toJson());

      // 3. Password awal masih = NIK -> ingatkan untuk ganti
      if (userData['must_change_password'] == true) {
        if (!mounted) return;
        _showSnackBar(
          'Silakan ganti kata sandi Anda terlebih dahulu',
          Colors.orange,
        );
      }

      if (!mounted) return;
      await _selesaikanLogin(user);
    } catch (e) {
      _showSnackBar('Terjadi kesalahan koneksi: $e', Colors.red);
      _refreshCaptcha();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _dashboardForRole(AppUser user) {
    return PegawaiDashboard(user: user);
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        elevation: 6,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 400;
    final isVerySmallScreen = size.height < 600;
    final double verticalPad = isVerySmallScreen ? 10 : 16;

    return Scaffold(
      backgroundColor: Colors.white,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Stack(
          children: [
            // Background air bersih di balik kartu login
            Positioned.fill(
              child: Image.asset(
                'assets/images/bg_air.jpg',
                fit: BoxFit.cover,
              ),
            ),

            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final minBodyHeight =
                      (constraints.maxHeight - verticalPad * 2)
                          .clamp(0.0, double.infinity);

                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmallScreen ? 16 : 24,
                      vertical: verticalPad,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: minBodyHeight),
                      child: Center(
                        child: FadeTransition(
                          opacity: _fadeAnim,
                          child: SlideTransition(
                            position: _slideAnim,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                _buildHeader(
                                  isSmallScreen: isSmallScreen,
                                  isVerySmallScreen: isVerySmallScreen,
                                ),
                                SizedBox(height: isVerySmallScreen ? 12 : 16),
                                _buildGlassLoginCard(
                                  isSmallScreen: isSmallScreen,
                                ),
                                const SizedBox(height: 14),
                                _buildFooterBadge(),
                              ],
                            ),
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
    );
  }

  /// Kartu login utama dengan ukuran ringkas asli dan efek frosted glassmorphism.
  Widget _buildGlassLoginCard({
    required bool isSmallScreen,
  }) {
    const double cardRadius = 20;

    return Container(
      constraints: const BoxConstraints(maxWidth: 350),
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cardRadius),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(cardRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: CustomPaint(
            foregroundPainter: const _GlassEdgePainter(radius: cardRadius),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 18 : 22,
                vertical: isSmallScreen ? 18 : 20,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(cardRadius),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.80),
                    const Color(0xFFF0F9FF).withValues(alpha: 0.68),
                  ],
                ),
              ),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildLabeledField(
                      label: 'NIK',
                      controller: _nikController,
                      focusNode: _nikFocusNode,
                      icon: Icons.badge_outlined,
                      hint: 'Masukkan NIK',
                      inputType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => _passwordFocusNode.requestFocus(),
                      autofillHints: const [AutofillHints.username],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(20),
                      ],
                      isSmall: isSmallScreen,
                    ),
                    const SizedBox(height: 10),
                    _buildLabeledField(
                      label: 'Kata Sandi',
                      controller: _passwordController,
                      focusNode: _passwordFocusNode,
                      icon: Icons.lock_outline_rounded,
                      hint: 'Masukkan kata sandi',
                      obscure: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) {
                        if (!_isLoading && !_isLockedOut) _login();
                      },
                      autofillHints: const [AutofillHints.password],
                      suffix: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: _navy.withValues(alpha: 0.55),
                          size: 18,
                        ),
                        onPressed: () {
                          setState(
                              () => _obscurePassword = !_obscurePassword);
                        },
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        splashRadius: 18,
                      ),
                      isSmall: isSmallScreen,
                    ),
                    const SizedBox(height: 10),
                    _buildCaptchaSection(),
                    const SizedBox(height: 10),
                    _buildIngatSaya(isSmallScreen),
                    if (_akunTersimpan.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _buildDaftarAkunTersimpan(isSmallScreen),
                    ],
                    if (_isLockedOut) ...[
                      const SizedBox(height: 10),
                      _buildStatusBanner(
                        icon: Icons.lock_clock_rounded,
                        message:
                            'Akun dikunci sementara (${_formatLockoutTime(_remainingLockout)})',
                        accentColor: const Color(0xFFDC2626),
                        textColor: const Color(0xFF991B1B),
                        backgroundColor:
                            const Color(0xFFFEF2F2).withValues(alpha: 0.86),
                        borderColor:
                            const Color(0xFFFCA5A5).withValues(alpha: 0.85),
                      ),
                    ] else if (_failedAttempts > 0) ...[
                      const SizedBox(height: 8),
                      _buildStatusBanner(
                        icon: Icons.warning_amber_rounded,
                        message:
                            'Gagal: $_failedAttempts/$_maxFailedAttempts (Sisa ${_maxFailedAttempts - _failedAttempts}x)',
                        accentColor: const Color(0xFFD97706),
                        textColor: const Color(0xFF92400E),
                        backgroundColor:
                            const Color(0xFFFFFBEB).withValues(alpha: 0.88),
                        borderColor:
                            const Color(0xFFFCD34D).withValues(alpha: 0.80),
                      ),
                    ],
                    const SizedBox(height: 14),
                    _buildLoginButton(),
                    const SizedBox(height: 10),
                    const Text(
                      'Pendaftaran & lupa kata sandi melalui website resmi',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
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
  }

  Widget _buildStatusBanner({
    required IconData icon,
    required String message,
    required Color accentColor,
    required Color textColor,
    required Color backgroundColor,
    required Color borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, color: accentColor, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Header tanpa kotak: logo bulat penuh seperti semula, SIMPEG Mobile, lalu nama perusahaan.
  Widget _buildHeader({
    required bool isSmallScreen,
    required bool isVerySmallScreen,
  }) {
    final double logoSize = isSmallScreen ? 48 : 54;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: logoSize,
          height: logoSize,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: _navy.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_navy, _navyLight],
                    ),
                  ),
                  child: const Icon(
                    Icons.water_drop_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'SIMPEG Mobile',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isSmallScreen ? 17 : 19,
            fontWeight: FontWeight.w800,
            color: _navy,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'PERUMDAM TIRTA DARMA AYU',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isSmallScreen ? 9.5 : 10.5,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF475569),
            letterSpacing: 1.1,
          ),
        ),
      ],
    );
  }

  /// Widget Cloudflare Turnstile Captcha dalam wadah kaca transparan.
  Widget _buildCaptchaSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Verifikasi Keamanan',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: _textDark,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 6),
        TurnstileCaptchaWidget(
          key: _turnstileKey,
          siteKey: LoginScreen.turnstileSiteKey,
          baseUrl: ApiService.rootHost,
          backgroundColor: Colors.white.withValues(alpha: 0.64),
          borderColor: _borderColor.withValues(alpha: 0.38),
          borderRadius: 12,
          onVerified: (token) {
            setState(() => _captchaToken = token);
          },
          onExpired: () {
            setState(() => _captchaToken = null);
          },
          onError: (err) {
            setState(() => _captchaToken = null);
          },
        ),
      ],
    );
  }

  Widget _buildLoginButton() {
    final locked = _isLockedOut;
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: locked ? null : _navy,
          gradient: locked
              ? const LinearGradient(
                  colors: [Color(0xFF94A3B8), Color(0xFF64748B)],
                )
              : null,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: locked
                  ? Colors.black.withValues(alpha: 0.12)
                  : _navy.withValues(alpha: _isLoading ? 0.08 : 0.24),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: (_isLoading || locked) ? null : _login,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            elevation: 0,
            shadowColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            disabledForegroundColor: Colors.white70,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (locked) ...[
                      const Icon(Icons.lock_clock_rounded,
                          color: Colors.white, size: 16),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      locked
                          ? 'TERKUNCI (${_formatLockoutTime(_remainingLockout)})'
                          : 'MASUK',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  /// Checkbox "Ingat saya" + tombol hapus seluruh kredensial.
  Widget _buildIngatSaya(bool isSmall) {
    return Row(
      children: [
        SizedBox(
          width: 20,
          height: 20,
          child: Checkbox(
            value: _ingatSaya,
            activeColor: _navy,
            side: BorderSide(
              color: _borderColor.withValues(alpha: 0.75),
              width: 1.4,
            ),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            onChanged: (v) => setState(() => _ingatSaya = v ?? false),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _ingatSaya = !_ingatSaya),
            child: Text(
              'Ingat saya di perangkat ini',
              style: TextStyle(
                fontSize: isSmall ? 11.5 : 12,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
          ),
        ),
        if (_akunTersimpan.isNotEmpty)
          TextButton(
            onPressed: _isLoading
                ? null
                : () async {
                    await RememberedAccountService.hapusSemua();
                    if (!mounted) return;
                    setState(() {
                      _akunTersimpan = const [];
                      _nikDipilih = null;
                      _ingatSaya = false;
                      _nikController.clear();
                      _passwordController.clear();
                    });
                    _showSnackBar('Semua akun tersimpan dihapus', _navy);
                  },
            style: TextButton.styleFrom(
              foregroundColor: _textMuted,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: const Size(0, 24),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Hapus semua',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }

  /// Daftar akun tersimpan dalam panel kaca frosted ringkas.
  Widget _buildDaftarAkunTersimpan(bool isSmall) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F9FF).withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFBAE6FD).withValues(alpha: 0.68),
          width: 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.switch_account_rounded,
                size: 13,
                color: _navy.withValues(alpha: 0.70),
              ),
              const SizedBox(width: 5),
              Text(
                'Akun tersimpan (${_akunTersimpan.length})',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ..._akunTersimpan.map((akun) {
            final terpilih = _nikDipilih == akun.nik;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _isLoading ? null : () => _pakaiAkun(akun),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: terpilih
                        ? _navy.withValues(alpha: 0.08)
                        : Colors.white.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: terpilih
                          ? _navy.withValues(alpha: 0.45)
                          : Colors.white.withValues(alpha: 0.90),
                      width: terpilih ? 1.2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: _navyLight,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          akun.inisial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              akun.nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isSmall ? 11 : 11.5,
                                fontWeight: FontWeight.w700,
                                color: _textDark,
                              ),
                            ),
                            Text(
                              'NIK ${akun.nik}',
                              style: const TextStyle(
                                fontSize: 9.5,
                                color: _textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (terpilih)
                        const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(Icons.check_circle_rounded,
                              size: 14, color: _navy),
                        ),
                      InkWell(
                        onTap: _isLoading ? null : () => _hapusAkun(akun),
                        borderRadius: BorderRadius.circular(12),
                        child: const Padding(
                          padding: EdgeInsets.all(3),
                          child: Icon(Icons.delete_outline_rounded,
                              size: 15, color: Color(0xFFE74C3C)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildLabeledField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    IconData? icon,
    String? hint,
    bool obscure = false,
    Widget? suffix,
    TextInputType? inputType,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    List<TextInputFormatter>? inputFormatters,
    List<String>? autofillHints,
    required bool isSmall,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: _textDark,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        AnimatedBuilder(
          animation: focusNode,
          builder: (context, child) {
            final hasFocus = focusNode.hasFocus;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              height: 40,
              decoration: BoxDecoration(
                color: hasFocus
                    ? Colors.white.withValues(alpha: 0.90)
                    : Colors.white.withValues(alpha: 0.64),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasFocus
                      ? _navy.withValues(alpha: 0.78)
                      : _borderColor.withValues(alpha: 0.38),
                  width: hasFocus ? 1.4 : 1.1,
                ),
                boxShadow: hasFocus
                    ? [
                        BoxShadow(
                          color: _navy.withValues(alpha: 0.12),
                          blurRadius: 8,
                          spreadRadius: 0.5,
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.55),
                          blurRadius: 0,
                          offset: const Offset(0, 1),
                        ),
                      ],
              ),
              child: Row(
                children: [
                  if (icon != null) ...[
                    const SizedBox(width: 10),
                    Icon(
                      icon,
                      color: hasFocus
                          ? _navy
                          : _navy.withValues(alpha: 0.65),
                      size: 17,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      obscureText: obscure,
                      cursorColor: _navy,
                      textAlignVertical: TextAlignVertical.center,
                      textInputAction: textInputAction,
                      onSubmitted: onSubmitted,
                      style: TextStyle(
                        color: _textDark,
                        fontSize: isSmall ? 13 : 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                      keyboardType: inputType,
                      inputFormatters: inputFormatters,
                      autofillHints: autofillHints,
                      decoration: InputDecoration(
                        isDense: true,
                        suffixIcon: suffix,
                        suffixIconConstraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 20,
                        ),
                        hintText: hint,
                        hintStyle: const TextStyle(
                          color: Color(0xFFA3AEBF),
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          vertical: 9,
                          horizontal: icon != null ? 2 : 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  /// Pil hak cipta transparan agar tetap kontras di atas gelombang air bawah.
  Widget _buildFooterBadge() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.56),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.85),
              width: 1,
            ),
          ),
          child: Text(
            '\u00A9 IT PERUMDAM Tirta Darma Ayu 2026',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _navy.withValues(alpha: 0.82),
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
    );
  }
}

/// Melukis tepian highlight spekular tipis pada permukaan kartu kaca.
class _GlassEdgePainter extends CustomPainter {
  final double radius;

  const _GlassEdgePainter({required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.75),
      Radius.circular(radius - 0.75),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.94),
          const Color(0xFFBAE6FD).withValues(alpha: 0.56),
        ],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _GlassEdgePainter oldDelegate) =>
      oldDelegate.radius != radius;
}
