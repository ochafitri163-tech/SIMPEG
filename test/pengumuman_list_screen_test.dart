import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simpeg_mobile/models/user_role.dart';
import 'package:simpeg_mobile/screens/shared/pengumuman_list_screen.dart';
import 'package:simpeg_mobile/services/api_service.dart';
import 'package:simpeg_mobile/services/theme_controller.dart';
import 'package:simpeg_mobile/widgets/feature_scaffold.dart';
import 'package:simpeg_mobile/widgets/glass_ui.dart';

const String _tinyPngDataUri =
    'data:application/octet-stream;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=';

class _NewsTestHttpHeaders extends Fake implements HttpHeaders {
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

class _NewsTestHttpResponse extends Stream<List<int>>
    with Fake
    implements HttpClientResponse {
  final List<int> _bytes;
  final HttpHeaders _headers = _NewsTestHttpHeaders();

  _NewsTestHttpResponse(String body) : _bytes = utf8.encode(body);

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

class _NewsTestHttpRequest extends Fake implements HttpClientRequest {
  final Uri url;
  final HttpHeaders _headers = _NewsTestHttpHeaders();

  _NewsTestHttpRequest(this.url);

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
    if (url.path.endsWith('/pengumuman')) {
      return _NewsTestHttpResponse(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': 101,
              'judul': 'Rapat Koordinasi Bulanan SDM',
              'isi': 'Seluruh pegawai diharapkan hadir tepat waktu.',
              'aktif': true,
              'prioritas': 'penting',
              'disematkan': false,
              'target_roles': [],
              'pembuat': 'SDM PERUMDAM',
              'created_at': '2026-11-26T07:24:00Z',
              'lampiran_url': _tinyPngDataUri,
              'lampiran_nama': 'banner.png',
            },
            {
              'id': 102,
              'judul': 'Sosialisasi Peraturan Perusahaan Terbaru',
              'isi': 'Penjelasan pembaruan aturan kepegawaian 2026.',
              'aktif': true,
              'prioritas': 'umum',
              'disematkan': false,
              'target_roles': [],
              'pembuat': 'SDM PERUMDAM',
              'created_at': '2026-11-27T02:21:00Z',
              'lampiran_url': null,
              'lampiran_nama': null,
            },
          ],
        }),
      );
    }
    return _NewsTestHttpResponse(jsonEncode({'success': true, 'data': []}));
  }
}

class _NewsTestHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _NewsTestHttpRequest(url);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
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

  Future<void> pumpBeritaScreen(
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
            home: const PengumumanListScreen(role: UserRole.pegawai),
          ),
        );
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)),
          );
          await tester.pump(const Duration(milliseconds: 60));
          if (find.text('Rapat Koordinasi Bulanan SDM').evaluate().isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();
      },
      createHttpClient: (_) => _NewsTestHttpClient(),
    );
  }

  testWidgets(
      'PengumumanListScreen renders frosted news layout with left image box and title/date beside it',
      (tester) async {
    await pumpBeritaScreen(tester, size: const Size(320, 568));

    expect(find.byType(FeatureScaffold), findsOneWidget);
    expect(find.byType(GlassSurface), findsWidgets);
    expect(find.text('Berita Pengumuman'), findsOneWidget);
    expect(find.text('Rapat Koordinasi Bulanan SDM'), findsOneWidget);
    expect(find.text('Sosialisasi Peraturan Perusahaan Terbaru'), findsOneWidget);

    // Gambar lampiran yang diinput tampil pada kotak gambar kiri, dan judul di samping kanannya.
    final imageFinder = find.byType(Image).first;
    expect(imageFinder, findsOneWidget);
    final imageRect = tester.getRect(imageFinder);
    final titleRect =
        tester.getRect(find.text('Rapat Koordinasi Bulanan SDM'));
    final dateRect = tester.getRect(find.text('26 Nov 2026, 14:24'));
    expect(titleRect.left, greaterThan(imageRect.right));
    expect(dateRect.left, greaterThan(imageRect.right));
    expect(dateRect.top, greaterThanOrEqualTo(titleRect.bottom - 1));
    expect(tester.takeException(), isNull);

    // Filter pencarian judul bekerja cleanly.
    await tester.enterText(find.byType(TextField), 'Sosialisasi');
    await tester.pumpAndSettle();
    expect(find.text('Rapat Koordinasi Bulanan SDM'), findsNothing);
    expect(find.text('Sosialisasi Peraturan Perusahaan Terbaru'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'PengumumanListScreen renders wide dark mode cleanly with centered glass cards',
      (tester) async {
    await pumpBeritaScreen(
      tester,
      size: const Size(1100, 760),
      themeMode: ThemeMode.dark,
    );

    expect(find.text('Berita Pengumuman'), findsOneWidget);
    expect(find.text('PENTING'), findsOneWidget);
    expect(find.text('INFO'), findsOneWidget);
    expect(find.text('Rapat Koordinasi Bulanan SDM'), findsOneWidget);
    expect(find.text('27 Nov 2026, 09:21'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
