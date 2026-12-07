import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simpeg_mobile/models/user_role.dart';
import 'package:simpeg_mobile/screens/pegawai/pegawai_dashboard.dart';
import 'package:simpeg_mobile/services/api_service.dart';
import 'package:simpeg_mobile/services/theme_controller.dart';
import 'package:simpeg_mobile/widgets/floating_nav_bar.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    ApiService.resetAuthCacheForTest();
    ThemeController.instance.uiVersion.value = UiVersion.v2;
    ThemeController.instance.themeMode.value = ThemeMode.light;
  });

  const sampleUser = AppUser(
    nik: '1711179',
    name: 'Nandang Mulyana',
    jabatan: 'Staf Teknik',
    unitKerja: 'Bagian Distribusi',
    unitKerjaSingkat: 'Distribusi',
    golongan: 'II/C',
    role: UserRole.pegawai,
  );

  testWidgets(
      'PegawaiDashboard renders frosted glassmorphism cleanly on narrow phone without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: PegawaiDashboard(user: sampleUser),
      ),
    );
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.text('PERUMDAM TIRTA DARMA AYU'), findsOneWidget);
    expect(find.text('Nandang Mulyana'), findsWidgets);
    expect(find.text('Tingkat Kehadiran'), findsOneWidget);
    expect(find.text('MENU UTAMA'), findsOneWidget);
    expect(find.text('Payroll'), findsOneWidget);
    expect(
      find.text('Tunjangan Pendidikan\n& Insentif Pekerjaan'),
      findsOneWidget,
    );
    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Pindah ke tab tengah ("Kelola Pengaduan") di layar sempit 320px.
    await tester.tap(find.byIcon(Icons.fact_check_outlined));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.descendant(
        of: find.byType(FloatingNavBar),
        matching: find.text('Kelola Pengaduan'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      'PegawaiDashboard renders glassmorphism Bento layout cleanly on wide screen in dark mode',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    ThemeController.instance.themeMode.value = ThemeMode.dark;

    await tester.pumpWidget(
      MaterialApp(
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData.dark(useMaterial3: true),
        home: const PegawaiDashboard(user: sampleUser),
      ),
    );
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.text('Nandang Mulyana'), findsWidgets);
    expect(find.text('Hadir'), findsOneWidget);
    expect(find.text('Telat'), findsOneWidget);
    expect(find.text('Izin'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
