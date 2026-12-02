import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simpeg_mobile/models/user_role.dart';
import 'package:simpeg_mobile/screens/pegawai/absensi_detail_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/absensi_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/cv_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/dokumen_resmi_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/golongan_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/kebijakan_privasi_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/keluarga_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/pendidikan_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/pengajuan_cuti_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/pengaturan_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/prestasi_sanksi_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/prestasi_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/tentang_aplikasi_screen.dart';
import 'package:simpeg_mobile/services/api_service.dart';
import 'package:simpeg_mobile/services/theme_controller.dart';
import 'package:simpeg_mobile/widgets/feature_scaffold.dart';
import 'package:simpeg_mobile/widgets/glass_ui.dart';

class _TestHttpHeaders extends Fake implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void removeAll(String name) {}

  @override
  void forEach(void Function(String name, List<String> values) action) {}

  @override
  List<String>? operator [](String name) => null;
}

class _TestHttpClientResponse extends Stream<List<int>>
    with Fake
    implements HttpClientResponse {
  final List<int> _bytes;
  final HttpHeaders _headers = _TestHttpHeaders();

  _TestHttpClientResponse(String body) : _bytes = utf8.encode(body);

  @override
  int get statusCode => 200;

  @override
  int get contentLength => _bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  HttpHeaders get headers => _headers;

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => 'OK';

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

class _TestHttpClientRequest extends Fake implements HttpClientRequest {
  final Uri url;
  final HttpHeaders _headers = _TestHttpHeaders();

  _TestHttpClientRequest(this.url);

  @override
  Encoding encoding = utf8;

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  @override
  HttpHeaders get headers => _headers;

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  void add(List<int> data) {}

  @override
  Future<HttpClientResponse> close() async {
    return _TestHttpClientResponse(_mockJsonForPath(url.path));
  }
}

class _TestHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _TestHttpClientRequest(url);
  }

  @override
  void close({bool force = false}) {}
}

String _mockJsonForPath(String path) {
  final now = DateTime.now();
  final today =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  if (path.endsWith('/profile')) {
    return jsonEncode({
      'success': true,
      'data': {
        'nik': '1711179',
        'name': 'Nandang Mulyana',
        'jabatan': 'Manajer Cabang Pelayanan Kedokan Bunder',
        'unit_kerja': 'Cabang Kedokan Bunder',
        'golongan': 'Staf Muda / C.1',
        'status': 'Pegawai Tetap',
        'tempat_tanggal_lahir': 'Indramayu, 12 Mei 1985',
        'status_pernikahan': 'Menikah',
        'alamat': 'Jl. Ir. H. Juanda No. 10, Indramayu',
        'no_telp': '081234567890',
        'email': 'nandang@perumdam.test',
        'riwayat_golongan': [
          {
            'golongan': 'VII',
            'pangkat': 'Staf Muda / VII',
            'tmt': '2024-04-01',
            'no_sk': '823/12/SDM/2024',
          },
        ],
        'pendidikan': [
          {
            'jenjang': 'S.1',
            'jurusan': 'Teknik Lingkungan',
            'tahun_lulus': '2009',
            'nama_sekolah': 'Universitas Pasundan',
            'kota_lulus': 'Bandung',
          },
        ],
        'keluarga': [
          {
            'id': 1,
            'nama': 'Siti Aminah',
            'hubungan': 'Istri',
            'tanggal_lahir': '1988-08-14',
            'pekerjaan': 'Ibu Rumah Tangga',
          },
        ],
        'riwayat_jabatan': [
          {
            'jabatan': 'Manajer Cabang Pelayanan Kedokan Bunder',
            'unit_kerja': 'Cabang Kedokan Bunder',
            'tmt': '2023-01-01',
          },
        ],
      },
    });
  }

  if (path.endsWith('/absensi')) {
    return jsonEncode({
      'success': true,
      'data': [
        {
          'tanggal': today,
          'jam_masuk': '07:45:00',
          'jam_pulang': '16:30:00',
          'status': 'Hadir',
        },
      ],
    });
  }

  if (path.endsWith('/prestasi')) {
    return jsonEncode({
      'success': true,
      'data': [
        {
          'id': 1,
          'judul': 'Pegawai Teladan Tahunan',
          'tanggal': '2025-11-10',
          'keterangan': 'Penghargaan kinerja pelayanan optimal.',
          'tingkat': 'Perusahaan',
        },
      ],
    });
  }

  if (path.endsWith('/sanksi')) {
    return jsonEncode({
      'success': true,
      'data': [
        {
          'jenis_sanksi': 'Teguran Lisan',
          'tanggal': '2024-03-11',
          'keterangan': 'Keterlambatan laporan harian cabang.',
          'tingkat': 'Ringan',
        },
      ],
    });
  }

  if (path.endsWith('/dokumen')) {
    return jsonEncode({
      'success': true,
      'data': [
        {
          'id': 1,
          'nik': '1711179',
          'kategori': 'sk',
          'judul': 'SK Kenaikan Pangkat Golongan VII',
          'nomor': '823/12/SDM/2024',
          'file_url': 'https://example.test/sk.pdf',
          'file_nama': 'SK_Golongan_VII.pdf',
          'created_at': '2026-01-15T08:00:00Z',
        },
      ],
    });
  }

  return jsonEncode({'success': true, 'data': []});
}

void main() {
  const samplePegawai = AppUser(
    nik: '1711179',
    name: 'Nandang Mulyana',
    jabatan: 'Manajer Cabang Pelayanan Kedokan Bunder',
    unitKerja: 'Cabang Kedokan Bunder',
    unitKerjaSingkat: 'Kedokan Bunder',
    golongan: 'Staf Muda / C.1',
    role: UserRole.pegawai,
  );

  const sampleSdm = AppUser(
    nik: '1700001',
    name: 'Admin SDM',
    jabatan: 'Kepala Bagian SDM',
    unitKerja: 'SDM',
    unitKerjaSingkat: 'SDM',
    golongan: 'IV/A',
    role: UserRole.sdm,
  );

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/device_info'),
      (_) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (_) async => null,
    );
    SharedPreferences.setMockInitialValues({});
    ApiService.resetAuthCacheForTest();
    ThemeController.instance.uiVersion.value = UiVersion.v2;
    ThemeController.instance.themeMode.value = ThemeMode.light;
  });

  Future<void> pumpSubscreen(
    WidgetTester tester, {
    required Widget screen,
    required Size size,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    ThemeController.instance.themeMode.value = themeMode;

    await HttpOverrides.runZoned(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            themeMode: themeMode,
            darkTheme: ThemeData.dark(useMaterial3: true),
            home: screen,
          ),
        );
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)),
          );
          await tester.pump(const Duration(milliseconds: 50));
          if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
            break;
          }
        }
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.pumpAndSettle();
      },
      createHttpClient: (_) => _TestHttpClient(),
    );
  }

  testWidgets(
      'AbsensiScreen & AbsensiDetailScreen render frosted glass without overflow on 320px phone',
      (tester) async {
    await pumpSubscreen(
      tester,
      screen: const AbsensiScreen(),
      size: const Size(320, 568),
    );

    expect(find.byType(FeatureScaffold), findsOneWidget);
    expect(find.byType(GlassAtmosphere), findsOneWidget);
    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.text('Tingkat Kehadiran'), findsOneWidget);
    expect(find.text('CATATAN'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpSubscreen(
      tester,
      screen: const AbsensiDetailScreen(),
      size: const Size(320, 568),
      themeMode: ThemeMode.dark,
    );

    expect(find.text('RINCIAN JAM KEDATANGAN PER PERIODE'), findsOneWidget);
    expect(find.byType(GlassMetricTile), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Golongan, Prestasi, Pendidikan, and Keluarga render populated glass cards cleanly',
      (tester) async {
    await pumpSubscreen(
      tester,
      screen: const GolonganScreen(user: samplePegawai),
      size: const Size(320, 568),
    );
    expect(find.text('Riwayat Golongan'), findsOneWidget);
    expect(find.text('Golongan VII'), findsOneWidget);
    expect(find.text('Saat Ini'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpSubscreen(
      tester,
      screen: const PrestasiScreen(user: samplePegawai),
      size: const Size(320, 568),
      themeMode: ThemeMode.dark,
    );
    expect(find.text('Prestasi Pegawai'), findsOneWidget);
    expect(find.text('Pegawai Teladan Tahunan'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpSubscreen(
      tester,
      screen: const PendidikanScreen(user: samplePegawai),
      size: const Size(320, 568),
    );
    expect(find.byType(FeatureScaffold), findsOneWidget);
    expect(find.text('Pendidikan'), findsOneWidget);
    expect(find.text('Teknik Lingkungan'), findsOneWidget);
    expect(find.text('Cek Detail'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpSubscreen(
      tester,
      screen: const KeluargaScreen(user: samplePegawai),
      size: const Size(320, 568),
      themeMode: ThemeMode.dark,
    );
    expect(find.text('Data Keluarga'), findsOneWidget);
    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('Istri'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'CvScreen, DokumenResmiScreen, PrestasiSanksiScreen, and Cuti approver view render glassmorphism cleanly',
      (tester) async {
    await pumpSubscreen(
      tester,
      screen: const CvScreen(user: samplePegawai),
      size: const Size(320, 568),
    );
    expect(find.text('Curriculum Vitae'), findsOneWidget);
    expect(find.text('CURRICULUM VITAE'), findsOneWidget);
    expect(find.text('NANDANG MULYANA'), findsOneWidget);
    expect(find.byType(GlassSurface), findsWidgets);
    expect(tester.takeException(), isNull);

    await pumpSubscreen(
      tester,
      screen: const DokumenResmiScreen(user: samplePegawai),
      size: const Size(320, 568),
      themeMode: ThemeMode.dark,
    );
    expect(find.byType(FeatureScaffold), findsOneWidget);
    expect(find.text('Dokumen Surat (SDM)'), findsOneWidget);
    expect(find.text('SK Kenaikan Pangkat Golongan VII'), findsOneWidget);
    expect(find.text('Belum Ada Dokumen Diklat'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpSubscreen(
      tester,
      screen: const PrestasiSanksiScreen(user: samplePegawai),
      size: const Size(320, 568),
    );
    expect(find.byType(GlassSegmentedTabBar<int>), findsOneWidget);
    expect(find.text('Pegawai Teladan Tahunan'), findsOneWidget);
    await tester.tap(find.text('Sanksi'));
    await tester.pumpAndSettle();
    expect(find.text('Teguran Lisan'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpSubscreen(
      tester,
      screen: const PengajuanCutiScreen(user: sampleSdm),
      size: const Size(320, 568),
      themeMode: ThemeMode.dark,
    );
    expect(find.text('Cuti Pegawai'), findsOneWidget);
    expect(find.text('Cuti Saya'), findsOneWidget);
    expect(find.text('Kelola & Verifikasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'PengaturanScreen, KebijakanPrivasiScreen, and TentangAplikasiScreen render glassmorphism cleanly on narrow & wide screens',
      (tester) async {
    await pumpSubscreen(
      tester,
      screen: const PengaturanScreen(),
      size: const Size(320, 568),
    );
    expect(find.byType(FeatureScaffold), findsOneWidget);
    expect(find.byType(GlassSectionLabel), findsWidgets);
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Pengingat Absensi'), findsOneWidget);
    expect(find.text('Mode Gelap'), findsOneWidget);
    expect(find.text('Kebijakan Privasi'), findsOneWidget);
    expect(find.text('Tentang Aplikasi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    expect(ThemeController.instance.themeMode.value, ThemeMode.dark);
    expect(tester.takeException(), isNull);

    await pumpSubscreen(
      tester,
      screen: const KebijakanPrivasiScreen(),
      size: const Size(1100, 760),
      themeMode: ThemeMode.dark,
    );
    expect(find.text('Kebijakan Privasi'), findsOneWidget);
    expect(find.text('Data yang Kami Kumpulkan'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpSubscreen(
      tester,
      screen: const TentangAplikasiScreen(),
      size: const Size(320, 568),
      themeMode: ThemeMode.dark,
    );
    expect(find.text('Tentang Aplikasi'), findsOneWidget);
    expect(find.text('SIMPEG Mobile'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
