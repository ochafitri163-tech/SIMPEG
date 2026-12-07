import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simpeg_mobile/models/absensi_service.dart';
import 'package:simpeg_mobile/models/user_role.dart';
import 'package:simpeg_mobile/screens/pegawai/absensi_detail_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/absensi_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/pegawai_dashboard.dart';
import 'package:simpeg_mobile/services/api_service.dart';
import 'package:simpeg_mobile/services/theme_controller.dart';

class _AbsensiTestHeaders extends Fake implements HttpHeaders {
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

class _AbsensiTestResponse extends Stream<List<int>>
    with Fake
    implements HttpClientResponse {
  final List<int> _bytes;
  final HttpHeaders _headers = _AbsensiTestHeaders();

  _AbsensiTestResponse(String body) : _bytes = utf8.encode(body);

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

class _AbsensiTestRequest extends Fake implements HttpClientRequest {
  final Uri url;
  final HttpHeaders _headers = _AbsensiTestHeaders();

  _AbsensiTestRequest(this.url);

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
    if (url.path.endsWith('/absensi')) {
      return _AbsensiTestResponse(jsonEncode(_sampleWebAbsensiResponse()));
    }
    return _AbsensiTestResponse(jsonEncode({'success': true, 'data': []}));
  }
}

class _AbsensiTestHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _AbsensiTestRequest(url);
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _sampleWebAbsensiResponse() {
  return {
    'success': true,
    'message': 'Data absensi berhasil diambil',
    'summary': {
      'bulan_label': 'November 2026',
      'tahun': 2026,
      'bulan': 11,
      'hari_kerja': 25,
      'hadir': 24,
      'telat': 5,
      'izin': 1,
      'has_data': true,
      'sumber': 'attendance',
    },
    'rekap_bulanan': [
      {
        'id': 12,
        'tahun': 2026,
        'bulan': 11,
        'bulan_label': 'November 2026',
        'tgl_rekap_absen': '2026-11-01',
        'hari_kerja': 25,
        'hadir': 24,
        'telat': 5,
        'izin': 1,
        'telat_a': 2,
        'telat_b': 1,
        'telat_c': 0,
        'telat_d': 1,
        'pulang_cepat': 0,
        'no_in_out': 1,
        'apel_hari_besar': 1,
      },
      {
        'id': 8,
        'tahun': 2026,
        'bulan': 10,
        'bulan_label': 'Oktober 2026',
        'tgl_rekap_absen': '2026-10-01',
        'hari_kerja': 25,
        'hadir': 25,
        'telat': 0,
        'izin': 0,
        'telat_a': 0,
        'telat_b': 0,
        'telat_c': 0,
        'telat_d': 0,
        'pulang_cepat': 0,
        'no_in_out': 0,
        'apel_hari_besar': 0,
      },
    ],
    'data': [],
  };
}

void main() {
  const samplePegawai = AppUser(
    nik: '1711179',
    name: 'Nandang Mulyana',
    jabatan: 'Manajer Cabang',
    unitKerja: 'Cabang Kedokan Bunder',
    unitKerjaSingkat: 'Kedokan Bunder',
    golongan: 'C.4',
    role: UserRole.pegawai,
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

  test('AbsensiService parses web rekap_bulanan & daily fallback datetime formats accurately',
      () {
    final overview = AbsensiService.parseOverviewResponse(
      _sampleWebAbsensiResponse(),
      fallbackBulanLabel: 'Desember 2026',
    );

    expect(overview.summary.bulanLabel, 'November 2026');
    expect(overview.summary.hariKerja, 25);
    expect(overview.summary.hadir, 24);
    expect(overview.summary.telat, 5);
    expect(overview.summary.izin, 1);
    expect(overview.summary.persentaseKehadiran, 96);
    expect(overview.rekapBulanan, hasLength(2));
    expect(overview.rekapBulanan.first.label, 'November 2026');
    expect(overview.rekapBulanan.first.bucket0730_0800, 2);
    expect(overview.rekapBulanan.first.bucket0801_0830, 1);
    expect(overview.rekapBulanan.first.bucketAfter0900, 1);
    expect(overview.rekapBulanan.first.noInOut, 1);
    expect(overview.rekapBulanan.first.apelHariBesar, 1);
    expect(overview.rekapBulanan.first.totalTelat, 5);

    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final dailyOverview = AbsensiService.parseOverviewResponse({
      'success': true,
      'data': [
        {
          'tanggal': todayStr,
          'jam_masuk': '$todayStr 08:15:00',
          'jam_pulang': '$todayStr 15:30:00',
          'status': 'telat',
        },
      ],
    }, fallbackBulanLabel: 'Desember 2026');

    expect(dailyOverview.summary.sumber, 'absensi_harian');
    expect(dailyOverview.summary.telat, 1);
    expect(dailyOverview.rekapBulanan.first.bucket0801_0830, 1);
    expect(dailyOverview.rekapBulanan.first.pulangSebelum1600, 1);
    expect(dailyOverview.rekapBulanan.first.totalTelat, 1);
  });

  Future<void> pumpWithMockHttp(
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
          await tester.pump(const Duration(milliseconds: 60));
          if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();
      },
      createHttpClient: (_) => _AbsensiTestHttpClient(),
    );
  }

  testWidgets(
      'AbsensiScreen, AbsensiDetailScreen, and PegawaiDashboard display SET Absensi web rekap cleanly',
      (tester) async {
    await pumpWithMockHttp(
      tester,
      screen: const AbsensiScreen(),
      size: const Size(320, 568),
    );
    expect(find.text('November 2026 · 24/25 hari kerja'), findsOneWidget);
    expect(find.text('96%'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Lihat Semua Periode (2)'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No In - Out'), findsOneWidget);
    expect(find.text('Apel Hari Besar'), findsOneWidget);
    expect(find.text('Lihat Semua Periode (2)'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpWithMockHttp(
      tester,
      screen: const AbsensiDetailScreen(),
      size: const Size(320, 568),
      themeMode: ThemeMode.dark,
    );
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Hadir 24 hr'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Oktober 2026'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Oktober 2026'), findsOneWidget);
    expect(find.text('No In - Out'), findsWidgets);
    expect(find.text('Apel Hari Besar'), findsWidgets);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1100, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ThemeController.instance.themeMode.value = ThemeMode.dark;

    await HttpOverrides.runZoned(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            themeMode: ThemeMode.dark,
            darkTheme: ThemeData.dark(useMaterial3: true),
            home: const PegawaiDashboard(user: samplePegawai),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pump(const Duration(milliseconds: 500));
      },
      createHttpClient: (_) => _AbsensiTestHttpClient(),
    );

    expect(find.text('RINGKASAN KEHADIRAN · NOVEMBER 2026'), findsOneWidget);
    expect(find.text('96%'), findsOneWidget);
    expect(find.text('24 Hari'), findsOneWidget);
    expect(find.text('5 Hari'), findsOneWidget);
    expect(find.text('1 Hari'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
