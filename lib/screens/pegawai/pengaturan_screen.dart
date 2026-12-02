import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/android_notification_compat_service.dart';
import '../../services/notification_service.dart';
import '../../services/theme_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/feature_scaffold.dart';
import '../../widgets/glass_ui.dart';
import 'kebijakan_privasi_screen.dart';
import 'tentang_aplikasi_screen.dart';

class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen>
    with WidgetsBindingObserver {
  bool _notifAbsensi = true;
  bool _notifPengumuman = true;
  bool _isLoadingPref = true;
  bool _isSavingAbsensi = false;
  bool _isSavingPengumuman = false;
  AndroidNotificationDiagnostic? _androidDiag;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _muatPreferensi();
    _muatDiagnostikAndroid();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _muatDiagnostikAndroid();
    }
  }

  Future<void> _muatDiagnostikAndroid() async {
    final diag = await AndroidNotificationCompatService.getDiagnostic();
    if (mounted) {
      setState(() => _androidDiag = diag);
    }
  }

  Future<void> _muatPreferensi() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _notifAbsensi = prefs.getBool('pref_notif_absensi') ?? true;
          _notifPengumuman = prefs.getBool('pref_notif_pengumuman') ?? true;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingPref = false);
    }
  }

  Future<void> _simpanPreferensiNotif() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('pref_notif_absensi', _notifAbsensi);
      await prefs.setBool('pref_notif_pengumuman', _notifPengumuman);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan preferensi: $e')),
        );
      }
    }
  }

  Future<void> _onToggleAbsensi(bool value) async {
    setState(() {
      _notifAbsensi = value;
      _isSavingAbsensi = true;
    });

    if (value) {
      await NotificationService.instance.enableAbsensiReminder();
    } else {
      await NotificationService.instance.disableAbsensiReminder();
    }
    await _simpanPreferensiNotif();

    if (mounted) setState(() => _isSavingAbsensi = false);
  }

  Future<void> _onTogglePengumuman(bool value) async {
    setState(() {
      _notifPengumuman = value;
      _isSavingPengumuman = true;
    });

    if (value) {
      await NotificationService.instance.enablePengumumanNotif();
    } else {
      await NotificationService.instance.disablePengumumanNotif();
    }
    await _simpanPreferensiNotif();

    if (mounted) setState(() => _isSavingPengumuman = false);
  }

  @override
  Widget build(BuildContext context) {
    return FeatureScaffold(
      title: 'Pengaturan',
      subtitle: 'Preferensi aplikasi & akun',
      icon: Icons.settings_rounded,
      child: _isLoadingPref
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: GlassSectionLabel('NOTIFIKASI'),
                        ),
                        const SizedBox(height: 10),
                        InfoCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _SwitchRow(
                                icon: Icons.fact_check_rounded,
                                title: 'Pengingat Absensi',
                                subtitle: 'Notifikasi jam masuk & pulang',
                                value: _notifAbsensi,
                                isBusy: _isSavingAbsensi,
                                onChanged: _onToggleAbsensi,
                              ),
                              Divider(
                                height: 1,
                                indent: 66,
                                endIndent: 16,
                                color: AppColors.divider(context),
                              ),
                              _SwitchRow(
                                icon: Icons.campaign_rounded,
                                title: 'Pengumuman Kantor',
                                subtitle: 'Info & pengumuman dari PDAM',
                                value: _notifPengumuman,
                                isBusy: _isSavingPengumuman,
                                onChanged: _onTogglePengumuman,
                              ),
                            ],
                          ),
                        ),
                        if (_androidDiag != null) ...[
                          const SizedBox(height: 22),
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: GlassSectionLabel(
                                'KEANDALAN PUSH NOTIFICATION ANDROID'),
                          ),
                          const SizedBox(height: 10),
                          InfoCard(
                            padding: EdgeInsets.zero,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Column(
                                children: [
                                  _NavRow(
                                    icon: _androidDiag!.notificationsEnabled
                                        ? Icons.notifications_active_rounded
                                        : Icons.notifications_off_rounded,
                                    title: 'Izin Notifikasi Perangkat',
                                    subtitle: _androidDiag!.notificationsEnabled
                                        ? 'Aktif (Pop-up & status bar diizinkan)'
                                        : 'Terblokir — ketuk untuk mengaktifkan di Pengaturan HP',
                                    onTap: () async {
                                      await AndroidNotificationCompatService
                                          .openNotificationSettings();
                                    },
                                  ),
                                  Divider(
                                    height: 1,
                                    indent: 66,
                                    endIndent: 16,
                                    color: AppColors.divider(context),
                                  ),
                                  _NavRow(
                                    icon: _androidDiag!
                                            .ignoringBatteryOptimizations
                                        ? Icons.battery_charging_full_rounded
                                        : Icons.battery_saver_rounded,
                                    title: 'Optimasi Baterai Latar Belakang',
                                    subtitle: _androidDiag!
                                            .ignoringBatteryOptimizations
                                        ? 'Bebas pembatasan baterai (Push cepat masuk)'
                                        : 'Dibatasi penghemat baterai — ketuk untuk kecualikan SIMPEG',
                                    onTap: () async {
                                      await AndroidNotificationCompatService
                                          .openBatteryOptimizationSettings();
                                    },
                                  ),
                                  if (_androidDiag!.hasStrictOemPolicy) ...[
                                    Divider(
                                      height: 1,
                                      indent: 66,
                                      endIndent: 16,
                                      color: AppColors.divider(context),
                                    ),
                                    _NavRow(
                                      icon: Icons.security_rounded,
                                      title:
                                          'Autostart & Keamanan (${_androidDiag!.manufacturer.toUpperCase()})',
                                      subtitle: _androidDiag!.oemGuidance,
                                      onTap: () async {
                                        await AndroidNotificationCompatService
                                            .openOemAutostartSettings();
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: GlassSectionLabel('TAMPILAN'),
                        ),
                        const SizedBox(height: 10),
                        ValueListenableBuilder<ThemeMode>(
                          valueListenable: ThemeController.instance.themeMode,
                          builder: (context, mode, _) {
                            return InfoCard(
                              padding: EdgeInsets.zero,
                              child: _SwitchRow(
                                icon: Icons.dark_mode_rounded,
                                title: 'Mode Gelap',
                                subtitle:
                                    mode == ThemeMode.dark ? 'Aktif' : 'Nonaktif',
                                value: mode == ThemeMode.dark,
                                onChanged: (v) =>
                                    ThemeController.instance.setDark(v),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 22),
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: GlassSectionLabel('LAINNYA'),
                        ),
                        const SizedBox(height: 10),
                        InfoCard(
                          padding: EdgeInsets.zero,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Column(
                              children: [
                                _NavRow(
                                  icon: Icons.privacy_tip_outlined,
                                  title: 'Kebijakan Privasi',
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const KebijakanPrivasiScreen(),
                                    ),
                                  ),
                                ),
                                Divider(
                                  height: 1,
                                  indent: 66,
                                  endIndent: 16,
                                  color: AppColors.divider(context),
                                ),
                                _NavRow(
                                  icon: Icons.info_outline_rounded,
                                  title: 'Tentang Aplikasi',
                                  subtitle: 'SIMPEG Mobile V3',
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const TentangAplikasiScreen(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Center(
                          child: Text(
                            'SIMPEG Mobile · v3.0.0',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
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
}

/// Baris switch yang responsif bergaya frosted glass.
class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool isBusy;

  const _SwitchRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GlassIconBox(
            icon: icon,
            color: isDark ? const Color(0xFF38BDF8) : FeatureScaffold.accent,
            size: 38,
            iconSize: 18,
            borderRadius: 11,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  softWrap: true,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    softWrap: true,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          isBusy
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                )
              : Switch(
                  value: value,
                  onChanged: onChanged,
                  activeThumbColor: Colors.white,
                  activeTrackColor: const Color(0xFF0284C7),
                  inactiveThumbColor: isDark
                      ? const Color(0xFFCBD5E1)
                      : const Color(0xFF64748B),
                  inactiveTrackColor: isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : const Color(0xFFE2E8F0).withValues(alpha: 0.90),
                  trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return const Color(0xFF38BDF8).withValues(alpha: 0.55);
                    }
                    return AppColors.divider(context);
                  }),
                ),
        ],
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _NavRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              GlassIconBox(
                icon: icon,
                color: isDark
                    ? const Color(0xFF38BDF8)
                    : FeatureScaffold.accent,
                size: 38,
                iconSize: 18,
                borderRadius: 11,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      softWrap: true,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        softWrap: true,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}