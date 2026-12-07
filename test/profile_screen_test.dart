import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simpeg_mobile/models/user_role.dart';
import 'package:simpeg_mobile/screens/pegawai/profile_detail_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/profile_screen.dart';
import 'package:simpeg_mobile/services/theme_controller.dart';
import 'package:simpeg_mobile/widgets/glass_ui.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    ThemeController.instance.uiVersion.value = UiVersion.v2;
    ThemeController.instance.themeMode.value = ThemeMode.light;
  });

  const sampleUser = AppUser(
    nik: '1711179',
    name: 'Nandang Mulyana',
    jabatan: 'Manajer Cabang Pelayanan Kedokan Bunder',
    unitKerja: 'Cabang Kedokan Bunder',
    unitKerjaSingkat: 'Kedokan Bunder',
    golongan: 'Staf Muda / C.1',
    role: UserRole.pegawai,
  );

  testWidgets(
      'ProfileScreen renders glassmorphism body with solid navy topbar cleanly on narrow phone without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: ProfileScreen(user: sampleUser),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.text('Profil Saya'), findsOneWidget);
    expect(find.text('Nandang Mulyana'), findsOneWidget);
    expect(find.text('INFORMASI SAYA'), findsOneWidget);
    expect(find.text('Golongan & Jenjang Karier'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Gulir ke tombol Keluar lalu buka dialog konfirmasi kaca dan tutup via Batal.
    await tester.scrollUntilVisible(
      find.text('Keluar'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Keluar Akun?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar Akun?'), findsNothing);
  });

  testWidgets(
      'ProfileScreen renders glassmorphism cleanly on wide screen in dark mode',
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
        home: const ProfileScreen(user: sampleUser),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.text('Profil Saya'), findsOneWidget);
    expect(
      (tester.getCenter(find.text('Profil Saya')).dx -
              tester.getCenter(find.byType(Scaffold)).dx)
          .abs(),
      lessThan(1.0),
    );
    expect(find.text('NIK 1711179'), findsOneWidget);
    expect(find.text('Gol. Staf Muda / C.1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'ProfileDetailScreen renders glassmorphism with solid navy topbar cleanly on narrow phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: ProfileDetailScreen(user: sampleUser, showBackButton: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GlassAtmosphereBackground), findsOneWidget);
    expect(find.byType(GlassSurface), findsWidgets);
    expect(find.byType(GlassIconBox), findsWidgets);
    expect(find.byType(GlassSectionLabel), findsNWidgets(2));
    expect(find.text('Profil Saya'), findsOneWidget);
    expect(
      (tester.getCenter(find.text('Profil Saya')).dx -
              tester.getCenter(find.byType(Scaffold)).dx)
          .abs(),
      lessThan(1.0),
    );
    expect(find.text('DATA PRIBADI'), findsOneWidget);
    expect(find.text('KEPEGAWAIAN'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('Keluar'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Keluar Akun?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar Akun?'), findsNothing);
  });

  testWidgets(
      'ProfileDetailScreen renders glassmorphism cleanly on wide screen in dark mode',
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
        home: const ProfileDetailScreen(user: sampleUser, showBackButton: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GlassAtmosphereBackground), findsOneWidget);
    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.byType(GlassSurface), findsWidgets);
    expect(find.text('Profil Saya'), findsOneWidget);
    expect(
      (tester.getCenter(find.text('Profil Saya')).dx -
              tester.getCenter(find.byType(Scaffold)).dx)
          .abs(),
      lessThan(1.0),
    );
    expect(find.text('NIK 1711179'), findsOneWidget);
    expect(find.text('Gol. Staf Muda / C.1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
