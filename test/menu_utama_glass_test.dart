import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simpeg_mobile/models/user_role.dart';
import 'package:simpeg_mobile/screens/pegawai/insentif_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/lembur_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/payroll_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/pengaduan_pegawai_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/thr_screen.dart';
import 'package:simpeg_mobile/screens/pegawai/tunjangan_pendidikan_screen.dart';
import 'package:simpeg_mobile/services/api_service.dart';
import 'package:simpeg_mobile/services/theme_controller.dart';
import 'package:simpeg_mobile/widgets/feature_scaffold.dart';
import 'package:simpeg_mobile/widgets/glass_ui.dart';

class _MenuTestHttpHeaders extends Fake implements HttpHeaders {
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

class _MenuTestHttpResponse extends Stream<List<int>>
    with Fake
    implements HttpClientResponse {
  final List<int> _bytes;
  final HttpHeaders _headers = _MenuTestHttpHeaders();

  _MenuTestHttpResponse(String body) : _bytes = utf8.encode(body);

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

class _MenuTestHttpRequest extends Fake implements HttpClientRequest {
  final Uri url;
  final HttpHeaders _headers = _MenuTestHttpHeaders();

  _MenuTestHttpRequest(this.url);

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
    return _MenuTestHttpResponse(_mockMenuJsonForPath(url.path));
  }
}

class _MenuTestHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _MenuTestHttpRequest(url);
  }

  @override
  void close({bool force = false}) {}
}

String _mockMenuJsonForPath(String path) {
  if (path.endsWith('/payroll/slip-gaji')) {
    return jsonEncode({
      'success': true,
      'data': {
        'history': [
          {
            'periode': 'November 2026',
            'gapok': 4500000,
            'tunjangan_istri': 450000,
            'tunjangan_anak': 200000,
            'tunjangan_jabatan': 800000,
            'potongan_koperasi': 150000,
            'status': 'DITERBITKAN',
          },
          {
            'periode': 'Oktober 2026',
            'gapok': 4500000,
            'tunjangan_istri': 450000,
            'status': 'DITERBITKAN',
          },
        ],
      },
    });
  }

  if (path.endsWith('/payroll/thr')) {
    return jsonEncode({
      'success': true,
      'data': {
        'history': [
          {
            'tahun': '2026',
            'gapok': 10000000,
            'tanggal_cair': '2026-09-21',
            'status': 'Sudah Cair',
          },
        ],
      },
    });
  }

  if (path.endsWith('/payroll/tunjangan-pendidikan')) {
    return jsonEncode({
      'success': true,
      'data': {
        'list': [
          {
            'id': 1,
            'bulan_label': 'Juli 2026',
            'tahun': '2026',
            'tanggal_cair': '2026-07-10',
            'status': 'Sudah Cair',
            'gapok': 4500000,
            'tunjangan_istri': 450000,
            'tunjangan_anak': 200000,
            'potongan_koperasi': 100000,
            'potongan_kas': 50000,
          },
        ],
      },
    });
  }

  if (path.endsWith('/payroll/insentif')) {
    return jsonEncode({
      'success': true,
      'data': {
        'list': [
          {
            'judul': 'Insentif Triwulan IV',
            'periode': 'November 2026',
            'nominal': 1750000,
            'insentif_prestasi': 1750000,
          },
        ],
      },
    });
  }

  if (path.endsWith('/lembur')) {
    return jsonEncode({
      'success': true,
      'data': [
        {
          'bulan': 'November 2026',
          'jam_lembur': 12,
          'uang_lembur': 112500,
          'keterangan': 'Pemeliharaan jaringan pipa distribusi utama',
          'tanggal': '2026-11-20',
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

  Future<void> pumpMenuScreen(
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
        await tester.pumpAndSettle();
      },
      createHttpClient: (_) => _MenuTestHttpClient(),
    );
  }

  testWidgets(
      'PayrollScreen and ThrScreen render frosted glassmorphism cleanly on narrow & wide screens',
      (tester) async {
    await pumpMenuScreen(
      tester,
      screen: const PayrollScreen(user: samplePegawai),
      size: const Size(320, 568),
    );
    expect(find.byType(FeatureScaffold), findsOneWidget);
    expect(find.byType(GlassHeroBanner), findsOneWidget);
    expect(find.byType(GlassHighlightRow), findsOneWidget);
    expect(find.byType(GlassPrimaryButton), findsOneWidget);
    expect(find.text('Payroll'), findsOneWidget);
    expect(find.text('RINCIAN'), findsOneWidget);
    expect(find.text('Cek Detail'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpMenuScreen(
      tester,
      screen: const PayrollScreen(user: samplePegawai),
      size: const Size(1100, 760),
    );
    final payrollCardRect = tester.getRect(find.byType(InfoCard).first);
    final tunjJabatanRect = tester.getRect(find.text('Rp 800.000').first);
    expect(payrollCardRect.right - tunjJabatanRect.right, lessThan(24));
    final highlightFinder = find.byType(GlassHighlightRow).first;
    final highlightRect = tester.getRect(highlightFinder);
    final totalRect = tester.getRect(
      find.descendant(
        of: highlightFinder,
        matching: find.text('Rp 5.800.000'),
      ),
    );
    expect(highlightRect.right - totalRect.right, lessThan(20));
    expect(tester.takeException(), isNull);

    await pumpMenuScreen(
      tester,
      screen: const ThrScreen(user: samplePegawai),
      size: const Size(1100, 760),
      themeMode: ThemeMode.dark,
    );
    expect(find.byType(FeatureScaffold), findsOneWidget);
    expect(find.byType(GlassHeroBanner), findsOneWidget);
    expect(find.text('THR'), findsOneWidget);
    expect(find.text('THR terakhir cair'), findsOneWidget);
    expect(find.text('Rp 10.000.000'), findsWidgets);
    expect(find.text('Total THR'), findsOneWidget);
    final thrCardRect = tester.getRect(find.byType(InfoCard).first);
    final thrRowValueRect = tester.getRect(
      find.descendant(
        of: find.byType(InfoCard).first,
        matching: find.text('Rp 10.000.000'),
      ).first,
    );
    expect(thrCardRect.right - thrRowValueRect.right, lessThan(24));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'TunjanganPendidikanScreen, InsentifScreen, and LemburScreen render glassmorphism without overflow',
      (tester) async {
    await pumpMenuScreen(
      tester,
      screen: const TunjanganPendidikanScreen(user: samplePegawai),
      size: const Size(320, 568),
    );
    expect(find.byType(FeatureScaffold), findsOneWidget);
    expect(find.text('Tunjangan Pendidikan'), findsOneWidget);
    expect(find.text('Tunjangan Pendidikan Tahun 2026'), findsOneWidget);
    expect(find.text('Insentif Triwulan IV'), findsWidgets);
    expect(find.byType(GlassHighlightRow), findsOneWidget);
    expect(find.byType(GlassPrimaryButton), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpMenuScreen(
      tester,
      screen: const TunjanganPendidikanScreen(user: samplePegawai),
      size: const Size(1100, 760),
    );
    final pendGapokRect = tester.getRect(find.text('Rp 4.500.000').first);
    expect(pendGapokRect.right, greaterThan(850));
    expect(tester.takeException(), isNull);

    await pumpMenuScreen(
      tester,
      screen: const InsentifScreen(user: samplePegawai),
      size: const Size(320, 568),
      themeMode: ThemeMode.dark,
    );
    expect(find.text('Insentif Pekerjaan'), findsOneWidget);
    expect(find.text('Insentif Triwulan IV'), findsWidgets);
    expect(tester.takeException(), isNull);

    await pumpMenuScreen(
      tester,
      screen: const LemburScreen(user: samplePegawai),
      size: const Size(320, 568),
      themeMode: ThemeMode.dark,
    );
    expect(find.text('Lembur'), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('12 jam'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'PengaduanPegawaiScreen renders glassmorphism form cleanly in narrow light and wide dark modes',
      (tester) async {
    await pumpMenuScreen(
      tester,
      screen: const PengaduanPegawaiScreen(user: samplePegawai),
      size: const Size(320, 568),
    );
    expect(find.byType(FeatureScaffold), findsOneWidget);
    expect(find.text('Pengaduan Pegawai'), findsOneWidget);
    expect(find.text('Pilih Pegawai dari Data'), findsOneWidget);
    expect(find.text('Kirim Sebagai Pelapor Anonim'), findsNothing);
    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.byType(GlassPrimaryButton), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpMenuScreen(
      tester,
      screen: const PengaduanPegawaiScreen(user: samplePegawai),
      size: const Size(1100, 760),
      themeMode: ThemeMode.dark,
    );
    expect(find.text('Pengaduan Pegawai'), findsOneWidget);
    expect(find.text('Kirim Sebagai Pelapor Anonim'), findsNothing);
    expect(find.text('Kirim Pengaduan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
