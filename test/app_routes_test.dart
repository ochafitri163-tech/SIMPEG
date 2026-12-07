import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simpeg_mobile/models/user_role.dart';
import 'package:simpeg_mobile/screens/pegawai/pegawai_dashboard.dart';
import 'package:simpeg_mobile/screens/splash_screen.dart';
import 'package:simpeg_mobile/services/api_service.dart';
import 'package:simpeg_mobile/services/theme_controller.dart';
import 'package:simpeg_mobile/utils/app_routes.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    ApiService.resetAuthCacheForTest();
    ThemeController.instance.uiVersion.value = UiVersion.v2;
    ThemeController.instance.themeMode.value = ThemeMode.light;
  });

  testWidgets('buildSlideUpRoute animates destination upward from the bottom',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    buildSlideUpRoute(
                      const Scaffold(
                        body: Center(child: Text('Halaman Tujuan')),
                      ),
                    ),
                  );
                },
                child: const Text('Masuk'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Masuk'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    final startTop = tester.getTopLeft(find.text('Halaman Tujuan')).dy;
    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(startTop, greaterThan(screenHeight * 0.75));

    await tester.pump(const Duration(milliseconds: 240));
    final midTop = tester.getTopLeft(find.text('Halaman Tujuan')).dy;
    expect(midTop, lessThan(startTop));
    expect(midTop, greaterThan(0));

    await tester.pumpAndSettle();
    final endTop = tester.getTopLeft(find.text('Halaman Tujuan')).dy;
    expect(endTop, lessThan(midTop));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'SplashScreen transitions into PegawaiDashboard from bottom when already logged in',
      (tester) async {
    const sampleUser = AppUser(
      nik: '1711179',
      name: 'Nandang Mulyana',
      jabatan: 'Staf Teknik',
      unitKerja: 'Bagian Distribusi',
      unitKerjaSingkat: 'Distribusi',
      golongan: 'II/C',
      role: UserRole.pegawai,
    );

    SharedPreferences.setMockInitialValues({
      'auth_token': 'dummy-jwt-token',
      'user_session_json': jsonEncode(sampleUser.toJson()),
    });
    await tester.runAsync(() => ApiService.getAuthToken());

    await tester.pumpWidget(
      const MaterialApp(
        home: SplashScreen(),
      ),
    );

    // Tunggu _animDuration (900ms) + _holdDuration (1200ms) lalu beri beberapa pump frame
    // agar Future sesi selesai dan Navigator memulai transisi dari bawah.
    await tester.pump(const Duration(milliseconds: 2150));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byType(PegawaiDashboard), findsOneWidget);

    final startY = tester.getTopLeft(find.byType(PegawaiDashboard)).dy;
    expect(startY, greaterThan(0));

    await tester.pump(const Duration(milliseconds: 240));
    final midY = tester.getTopLeft(find.byType(PegawaiDashboard)).dy;
    expect(midY, lessThan(startY));

    await tester.pump(const Duration(milliseconds: 500));
    final endY = tester.getTopLeft(find.byType(PegawaiDashboard)).dy;
    expect(endY, equals(0));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
