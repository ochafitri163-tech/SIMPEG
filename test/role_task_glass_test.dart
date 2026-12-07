import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simpeg_mobile/models/pengaduan_service.dart';
import 'package:simpeg_mobile/models/user_role.dart';
import 'package:simpeg_mobile/screens/dirut/dashboard_dirut_screen.dart';
import 'package:simpeg_mobile/screens/kadiv/dashboard_kadiv_screen.dart';
import 'package:simpeg_mobile/screens/kspi/dashboard_kspi_screen.dart';
import 'package:simpeg_mobile/screens/sdm/dashboard_sdm_screen.dart';
import 'package:simpeg_mobile/screens/sdm/terbitkan_sk_screen.dart';
import 'package:simpeg_mobile/screens/tpdpk/dashboard_tpdpk_screen.dart';
import 'package:simpeg_mobile/services/api_service.dart';
import 'package:simpeg_mobile/widgets/feature_scaffold.dart';
import 'package:simpeg_mobile/widgets/glass_ui.dart';
import 'package:simpeg_mobile/widgets/role_task_glass.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/device_info'),
      (_) async => null,
    );
    SharedPreferences.setMockInitialValues({});
    ApiService.resetAuthCacheForTest();
    PengaduanService.resetLocalStateForTest();
  });

  const pelapor = AppUser(
    nik: '1711179',
    name: 'Nandang Mulyana',
    role: UserRole.pegawai,
  );
  const kadivUser = AppUser(
    nik: '1711251',
    name: 'Nurkhuliyah',
    jabatan: 'Kepala Divisi SPI (Teknik)',
    role: UserRole.kadivKategori,
    divisiKadiv: DivisiKadiv.teknik,
  );
  const dirutUser = AppUser(
    nik: '1711000',
    name: 'Nurpan',
    jabatan: 'Direktur Utama',
    role: UserRole.direktur,
  );
  const kspiUser = AppUser(
    nik: '1711161',
    name: 'Dodi Sudrajat',
    jabatan: 'Kepala SPI',
    role: UserRole.kspi,
  );
  const tpdpkUser = AppUser(
    nik: '1711999',
    name: 'Anggota TPDPK',
    jabatan: 'Tim TPDPK',
    role: UserRole.tpdpk,
  );
  const sdmUser = AppUser(
    nik: '1711254',
    name: 'Heddy Kelana, S.H.',
    jabatan: 'Manajer SDM',
    role: UserRole.sdm,
  );

  Future<void> pumpRoleScreen(
    WidgetTester tester,
    Widget screen, {
    required Size size,
    required ThemeMode mode,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(
      MaterialApp(
        themeMode: mode,
        darkTheme: ThemeData.dark(useMaterial3: true),
        home: screen,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
      'All Pengaduan role task screens render glassmorphism cleanly in light and dark modes',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await PengaduanService.submit(
      user: pelapor,
      kategori: 'Pelanggaran Teknik',
      judul: 'Pipa Bocor Jalan Merdeka',
      pihakTerlapor: 'Teknisi Uji',
      nikPelaku: '1711002',
      jabatanPelaku: 'Staf Teknik',
      deskripsi:
          'Pipa utama bocor dan belum diperbaiki sejak kemarin sore di lapangan.',
    );

    final cases = <({Widget widget, String title, bool expectCard})>[
      (
        widget: const DashboardKadivScreen(user: kadivUser),
        title: 'Tugas Verifikasi & Eksekusi',
        expectCard: true,
      ),
      (
        widget: const DashboardDirutScreen(user: dirutUser),
        title: 'Tugas Persetujuan Direktur',
        expectCard: false,
      ),
      (
        widget: const DashboardKspiScreen(user: kspiUser),
        title: 'Tugas Penetapan Eksekutor',
        expectCard: false,
      ),
      (
        widget: const DashboardTpdpkScreen(user: tpdpkUser),
        title: 'Tugas Investigasi TPDPK',
        expectCard: false,
      ),
      (
        widget: const DashboardSdmScreen(user: sdmUser),
        title: 'Tugas Tindak Lanjut SDM',
        expectCard: false,
      ),
    ];

    for (final entry in cases) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final size = mode == ThemeMode.light
            ? const Size(360, 740)
            : const Size(900, 760);
        await pumpRoleScreen(tester, entry.widget, size: size, mode: mode);

        expect(find.text(entry.title), findsOneWidget);
        expect(find.byType(GlassAtmosphere), findsOneWidget);
        expect(find.byType(GlassSurface), findsWidgets);
        expect(find.byType(RoleGlassTopHeader), findsOneWidget);
        expect(find.byType(RoleGlassProfileCard), findsOneWidget);
        if (entry.expectCard) {
          expect(find.byType(RoleGlassPengaduanCard), findsWidgets);
          expect(find.text('Tinjau & Verifikasi'), findsWidgets);
        }
        expect(tester.takeException(), isNull);
      }
    }

    // Verifikasi switcher KSPI <-> TPDPK pada DashboardKspiScreen tetap berfungsi.
    await pumpRoleScreen(
      tester,
      const DashboardKspiScreen(user: kspiUser),
      size: const Size(360, 740),
      mode: ThemeMode.light,
    );
    expect(find.byType(RoleGlassSwitcher), findsOneWidget);
    await tester.tap(find.text('Tugas TPDPK'));
    await tester.pumpAndSettle();
    expect(find.text('Tugas Investigasi TPDPK'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Verifikasi TerbitkanSkScreen memakai FeatureScaffold & GlassSurface tanpa overflow.
    await pumpRoleScreen(
      tester,
      const TerbitkanSkScreen(user: sdmUser),
      size: const Size(360, 740),
      mode: ThemeMode.dark,
    );
    expect(find.byType(FeatureScaffold), findsOneWidget);
    expect(find.byType(GlassAtmosphere), findsOneWidget);
    expect(find.byType(GlassSurface), findsWidgets);
    expect(find.text('Terbitkan SK Sanksi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
