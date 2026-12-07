import 'dart:async';
import 'package:flutter/material.dart';
import '../login_screen.dart';
import '../models/user_role.dart';
import '../services/api_service.dart';
import '../services/notification_nav_helper.dart';
import '../services/onesignal_service.dart';
import '../screens/pegawai/pegawai_dashboard.dart';
import '../utils/app_routes.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  static const _animDuration = Duration(milliseconds: 900);
  static const _holdDuration = Duration(milliseconds: 1200);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: _animDuration,
    )..forward();

    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _goToNextScreen();
  }

  Future<void> _goToNextScreen() async {
    await Future.delayed(_animDuration + _holdDuration);
    if (!mounted) return;

    Map<String, dynamic>? savedSession;
    bool hasToken = false;

    try {
      savedSession = await ApiService.getSavedUserSession()
          .timeout(const Duration(seconds: 4));
      hasToken = await ApiService.hasAuthToken()
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      savedSession = null;
      hasToken = false;
    }

    if (!mounted) return;

    Widget nextScreen = const LoginScreen();
    bool loggedIn = false;

    if (savedSession != null && hasToken) {
      try {
        // Auto-login: langsung ke Dashboard tanpa perlu login ulang
        final user = AppUser.fromJson(savedSession);
        unawaited(
          OneSignalService.instance.loginUser(
            user.nik,
            role: user.role.name,
            divisiKadiv: user.divisiKadiv?.name,
          ),
        );
        nextScreen = PegawaiDashboard(user: user);
        loggedIn = true;
      } catch (_) {
        nextScreen = const LoginScreen();
      }
    } else if (savedSession != null && !hasToken) {
      try {
        await ApiService.logout().timeout(const Duration(seconds: 3));
      } catch (_) {}
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      loggedIn
          ? buildSlideUpRoute(nextScreen)
          : buildFadeRoute(nextScreen),
    );
    if (loggedIn) {
      try {
        await NotificationNavHelper.markDashboardReadyAndFlush();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FadeTransition(
        opacity: _fade,
        child: ScaleTransition(
          scale: _scale,
          child: SizedBox.expand(
            child: Image.asset(
              // Foto splash screen yang kamu lampirkan.
              'assets/images/splash_bg.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}