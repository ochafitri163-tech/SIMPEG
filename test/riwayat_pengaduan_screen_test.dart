import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simpeg_mobile/models/pengaduan_model.dart';
import 'package:simpeg_mobile/models/pengaduan_service.dart';
import 'package:simpeg_mobile/models/user_role.dart';
import 'package:simpeg_mobile/screens/shared/riwayat_pengaduan_screen.dart';
import 'package:simpeg_mobile/services/api_service.dart';
import 'package:simpeg_mobile/services/theme_controller.dart';
import 'package:simpeg_mobile/widgets/feature_scaffold.dart';
import 'package:simpeg_mobile/widgets/glass_ui.dart';

class _RiwayatTestHttpHeaders extends Fake implements HttpHeaders {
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

class _RiwayatTestHttpResponse extends Stream<List<int>>
    with Fake
    implements HttpClientResponse {
  final List<int> _bytes = utf8.encode(jsonEncode({'success': true, 'data': []}));
  final HttpHeaders _headers = _RiwayatTestHttpHeaders();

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

class _RiwayatTestHttpRequest extends Fake implements HttpClientRequest {
  final HttpHeaders _headers = _RiwayatTestHttpHeaders();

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
  Future<HttpClientResponse> close() async => _RiwayatTestHttpResponse();
}

class _RiwayatTestHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _RiwayatTestHttpRequest();
  }

  @override
  void close({bool force = false}) {}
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

  setUp(() async {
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
    PengaduanService.resetLocalStateForTest();
    ThemeController.instance.uiVersion.value = UiVersion.v2;
    ThemeController.instance.themeMode.value = ThemeMode.light;

    await HttpOverrides.runZoned(
      () async {
        await PengaduanService.submit(
          user: samplePegawai,
          kategori: 'Pelanggaran Teknik',
          judul: 'Pipa Bocor Jalan Utama',
          pihakTerlapor: 'Teknisi Uji',
          nikPelaku: '1711002',
          jabatanPelaku: 'Staf Teknik',
          deskripsi:
              'Terjadi kebocoran pipa distribusi utama yang belum ditangani sejak kemarin.',
        );
        await PengaduanService.submit(
          user: samplePegawai,
          kategori: 'Pelanggaran Administrasi',
          judul: 'Laporan Kehadiran',
          pihakTerlapor: 'Staf Uji',
          nikPelaku: '1711003',
          jabatanPelaku: 'Staf Administrasi',
          deskripsi:
              'Rekap keterlambatan kerja pekan ini perlu verifikasi ulang bagian terkait.',
        );
        final rows = await PengaduanService.punyaSaya(nik: samplePegawai.nik);
        final doneRow =
            rows.firstWhere((r) => r['judul'] == 'Laporan Kehadiran');
        doneRow['status'] = PengaduanStatus.selesai.name;
      },
      createHttpClient: (_) => _RiwayatTestHttpClient(),
    );
  });

  Future<void> pumpRiwayat(
    WidgetTester tester, {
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
            home: const RiwayatPengaduanScreen(user: samplePegawai),
          ),
        );
        await tester.pumpAndSettle();
      },
      createHttpClient: (_) => _RiwayatTestHttpClient(),
    );
  }

  testWidgets(
      'RiwayatPengaduanScreen renders frosted glassmorphism with filter chips cleanly on narrow phone',
      (tester) async {
    await pumpRiwayat(tester, size: const Size(320, 568));

    expect(find.byType(FeatureScaffold), findsOneWidget);
    expect(find.byType(GlassSurface), findsWidgets);
    expect(find.byType(StatusBadge), findsNWidgets(2));
    expect(find.text('Riwayat Pengaduan'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Diproses'), findsOneWidget);
    expect(find.text('Selesai'), findsWidgets);
    expect(find.text('Pipa Bocor Jalan Utama'), findsOneWidget);
    expect(find.text('Laporan Kehadiran'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Selesai').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesai').first);
    await tester.pumpAndSettle();
    expect(find.text('Laporan Kehadiran'), findsOneWidget);
    expect(find.text('Pipa Bocor Jalan Utama'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'RiwayatPengaduanScreen aligns status badges to trailing edge on wide dark screen',
      (tester) async {
    await pumpRiwayat(
      tester,
      size: const Size(1100, 760),
      themeMode: ThemeMode.dark,
    );

    expect(find.text('Riwayat Pengaduan'), findsOneWidget);
    expect(find.text('Diarsipkan'), findsOneWidget);
    expect(find.text('Ketuk untuk lihat detail & alur status'), findsNWidgets(2));

    final cardFinder = find
        .ancestor(
          of: find.text('Pipa Bocor Jalan Utama'),
          matching: find.byType(GlassSurface),
        )
        .first;
    final badgeFinder = find
        .descendant(of: cardFinder, matching: find.byType(StatusBadge))
        .first;
    final cardRect = tester.getRect(cardFinder);
    final badgeRect = tester.getRect(badgeFinder);
    expect(cardRect.right - badgeRect.right, lessThan(24));

    // Tombol filter harus membentang penuh selebar card di bawahnya dan berwarna biru solid tanpa gradasi.
    final firstChipFinder = find
        .ancestor(
          of: find.text('Semua'),
          matching: find.byType(AnimatedContainer),
        )
        .first;
    final lastChipFinder = find
        .ancestor(
          of: find.text('Diarsipkan'),
          matching: find.byType(GlassSurface),
        )
        .first;
    final firstChipRect = tester.getRect(firstChipFinder);
    final lastChipRect = tester.getRect(lastChipFinder);
    expect((firstChipRect.left - cardRect.left).abs(), lessThan(1.0));
    expect((lastChipRect.right - cardRect.right).abs(), lessThan(1.0));

    final selectedBox = tester.widget<AnimatedContainer>(firstChipFinder);
    final selectedDeco = selectedBox.decoration as BoxDecoration;
    expect(selectedDeco.color, const Color(0xFF0D2C6E));
    expect(selectedDeco.gradient, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Tapping pengaduan opens Detail Pengaduan with glassmorphism in light and dark modes',
      (tester) async {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      final size =
          mode == ThemeMode.light ? const Size(360, 740) : const Size(800, 760);
      await pumpRiwayat(tester, size: size, themeMode: mode);

      await HttpOverrides.runZoned(
        () async {
          await tester.tap(find.text('Pipa Bocor Jalan Utama'));
          await tester.pumpAndSettle();
        },
        createHttpClient: (_) => _RiwayatTestHttpClient(),
      );

      expect(find.text('Detail Pengaduan'), findsOneWidget);
      expect(find.byType(GlassAtmosphere), findsWidgets);
      expect(find.byType(GlassSurface), findsWidgets);
      expect(find.byType(GlassIconBox), findsWidgets);
      expect(find.text('Pipa Bocor Jalan Utama'), findsOneWidget);
      expect(find.text('Riwayat Status'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Pihak Terlapor (Yang Diadukan)'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(find.text('Pihak Terlapor (Yang Diadukan)'), findsOneWidget);
      expect(find.text('Teknisi Uji'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
