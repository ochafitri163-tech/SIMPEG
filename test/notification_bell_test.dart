import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simpeg_mobile/models/pengaduan_service.dart';
import 'package:simpeg_mobile/models/user_role.dart';
import 'package:simpeg_mobile/services/api_service.dart';
import 'package:simpeg_mobile/services/theme_controller.dart';
import 'package:simpeg_mobile/widgets/glass_ui.dart';
import 'package:simpeg_mobile/widgets/notification_bell.dart';

class _NotifTestHttpHeaders extends Fake implements HttpHeaders {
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

class _NotifTestHttpResponse extends Stream<List<int>>
    with Fake
    implements HttpClientResponse {
  final List<int> _bytes = utf8.encode(jsonEncode({'success': true, 'data': []}));
  final HttpHeaders _headers = _NotifTestHttpHeaders();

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

class _NotifTestHttpRequest extends Fake implements HttpClientRequest {
  final HttpHeaders _headers = _NotifTestHttpHeaders();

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
  Future<HttpClientResponse> close() async => _NotifTestHttpResponse();
}

class _NotifTestHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _NotifTestHttpRequest();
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
    SharedPreferences.setMockInitialValues({'user_nik': samplePegawai.nik});
    ApiService.resetAuthCacheForTest();
    ThemeController.instance.uiVersion.value = UiVersion.v2;
    ThemeController.instance.themeMode.value = ThemeMode.light;
  });

  testWidgets(
      'NotificationBell renders empty frosted glass sheet cleanly on narrow phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await HttpOverrides.runZoned(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              appBar: AppBar(
                actions: const [
                  NotificationBell(role: UserRole.pegawai, user: samplePegawai),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.notifications_rounded));
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsOneWidget);
        expect(find.byType(GlassSurface), findsWidgets);
        expect(find.byType(GlassIconBox), findsWidgets);
        expect(find.text('Notifikasi'), findsOneWidget);
        expect(find.text('Tandai semua dibaca'), findsOneWidget);
        expect(find.text('Belum ada notifikasi.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      createHttpClient: (_) => _NotifTestHttpClient(),
    );
  });

  testWidgets(
      'NotificationBell renders populated glass cards in dark mode and preserves mark-all-read flow',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    ThemeController.instance.themeMode.value = ThemeMode.dark;

    await HttpOverrides.runZoned(
      () async {
        await NotificationService.kirimKeRole(
          role: UserRole.pegawai,
          judul: 'Pengumuman Baru',
          pesan: 'Rapat koordinasi bulanan pukul 09.00 WIB.',
        );
        await NotificationService.kirimKeRole(
          role: UserRole.pegawai,
          judul: 'Update Pengaduan PGD-202612-001',
          pesan: 'Status laporan diperbarui.',
          pengaduanId: 101,
        );

        await tester.pumpWidget(
          MaterialApp(
            themeMode: ThemeMode.dark,
            darkTheme: ThemeData.dark(useMaterial3: true),
            home: Scaffold(
              appBar: AppBar(
                actions: const [
                  NotificationBell(role: UserRole.pegawai, user: samplePegawai),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('2'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.notifications_rounded));
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsOneWidget);
        expect(find.byType(GlassSurface), findsNWidgets(2));
        expect(find.text('Pengumuman Baru'), findsOneWidget);
        expect(find.text('Update Pengaduan PGD-202612-001'), findsOneWidget);
        expect(find.byIcon(Icons.chevron_right_rounded), findsNWidgets(2));

        // Tombol "Tandai semua dibaca" harus rata di ujung kanan sejajar dengan tepi kanan kartu notifikasi.
        final markAllBtnRect = tester.getRect(find.byType(TextButton));
        final notifCardRect = tester.getRect(find.byType(GlassSurface).first);
        expect((markAllBtnRect.right - notifCardRect.right).abs(), lessThan(2.0));
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Tandai semua dibaca'));
        await tester.pumpAndSettle();

        expect(find.text('2'), findsNothing);
        expect(tester.takeException(), isNull);
      },
      createHttpClient: (_) => _NotifTestHttpClient(),
    );
  });
}
